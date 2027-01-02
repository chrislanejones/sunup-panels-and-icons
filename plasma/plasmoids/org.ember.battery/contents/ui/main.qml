import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5

PlasmoidItem {
    id: root
    property int percent: -1
    property string state_: ""
    property int minutes: -1
    readonly property bool charging: state_ === "Charging"
    // The ring is for running on the battery. Otherwise show a battery, with a bolt on the charger.
    readonly property bool inUse: state_ === "Discharging" && percent < 100
    readonly property bool plugged: state_ !== "" && state_ !== "Discharging" && state_ !== "Unknown"
    readonly property string helper: Qt.resolvedUrl("../code/battery.sh").toString().replace(/^file:\/\//, "")
    readonly property string cmd: "bash '" + helper.replace(/'/g, "'\\''") + "'"
    readonly property string words: {
        if (charging) return i18n("Charging")
        if (state_ === "Full") return i18n("Full")
        if (state_ === "Not charging") return i18n("Plugged in, holding at %1%", percent)
        return i18n("On battery")
    }
    readonly property string timeText: {
        if (minutes < 1 || minutes > 2880) return ""
        const h = Math.floor(minutes / 60), m = minutes % 60
        const t = h > 0 ? i18n("%1 h %2 min", h, m) : i18n("%1 min", m)
        return charging ? i18n("%1 until full", t) : i18n("%1 left", t)
    }
    Plasmoid.icon: "battery-good"
    Plasmoid.status: percent < 0 ? PlasmaCore.Types.HiddenStatus : (inUse && percent <= 15 ? PlasmaCore.Types.NeedsAttentionStatus : PlasmaCore.Types.ActiveStatus)
    toolTipMainText: percent < 0 ? i18n("No battery") : i18n("Battery %1%", percent)
    toolTipSubText: (timeText !== "" ? words + ", " + timeText : words)
        + (awake.length ? "\n" + i18n("Kept awake by %1", awake.map(a => a.who).join(", ")) : "")

    // power mode: the same three that Meta+B steps through
    readonly property string pp: "busctl --system %1 org.freedesktop.UPower.PowerProfiles /org/freedesktop/UPower/PowerProfiles org.freedesktop.UPower.PowerProfiles "
    readonly property string askMode: pp.replace("%1", "get-property") + "ActiveProfile Profiles"
    property string mode: ""
    property var modes: []
    P5.DataSource {
        id: power
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            if (source !== root.askMode) { root.askPower(); return }
            const out = data["stdout"] || "", now = out.match(/^s "([a-z-]+)"/)
            root.mode = now ? now[1] : ""
            root.modes = ["power-saver", "balanced", "performance"].filter(m => out.includes('"Profile" s "' + m + '"'))
        }
    }
    function askPower() { power.connectSource(askMode) }
    function useMode(m) { mode = m; power.connectSource(pp.replace("%1", "set-property") + "ActiveProfile s " + m) }
    onExpandedChanged: if (root.expanded) askPower()
    // keeps up with Meta+B while it is open
    Timer { interval: 2000; repeat: true; running: root.expanded; onTriggered: root.askPower() }
    Component.onCompleted: askPower()

    // who is keeping the computer awake, and why: [ { who, why } ]
    property var awake: []
    readonly property string askAwake: "busctl --user --json=short get-property org.kde.Solid.PowerManagement.PolicyAgent /org/kde/Solid/PowerManagement/PolicyAgent org.kde.Solid.PowerManagement.PolicyAgent ActiveInhibitions"
    P5.DataSource {
        id: waking
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            let list = []
            try { list = JSON.parse(data["stdout"]).data.map(x => ({ who: x[1], why: x[2] })) } catch (e) {}
            root.awake = list
        }
    }
    function lookAwake() { waking.connectSource(askAwake) }
    Timer { interval: root.expanded ? 2000 : 15000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.lookAwake() }

    P5.DataSource {
        id: ds
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            const p = (data["stdout"] || "").trim().split("|")
            if (p.length === 3) { root.percent = Number(p[0]); root.state_ = p[1]; root.minutes = Number(p[2]) }
            else if (source === root.cmd) root.percent = -1
        }
    }
    function refresh() { ds.connectSource(cmd) }
    // Look again right after the charger is plugged in or pulled out.
    P5.DataSource { engine: "powermanagement"; connectedSources: ["AC Adapter"]; onDataChanged: { root.refresh(); soon.restart() } }
    Timer { id: soon; interval: 1500; onTriggered: root.refresh() }
    Timer { interval: 5000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.refresh() }

    compactRepresentation: MouseArea {
        id: spot
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real room: (upright ? width : height) - 4
        // Under 24 the number is too small to read, so show the regular battery.
        readonly property bool ring: root.inUse && room >= 24
        // The same height as the tray grid and the Quick Settings drawing.
        readonly property real tile: Math.round(Math.min(upright ? width : height, 40) * 0.56)
        readonly property real dial: Math.min(room, tile)
        // the same step as Quick Settings and the tray icons beside it
        readonly property real along: Math.max(ring ? dial + 4 : cell.width + 6, Math.round((upright ? width : height) * 0.8))
        Layout.minimumWidth: upright ? -1 : along
        Layout.maximumWidth: upright ? Infinity : along
        Layout.minimumHeight: upright ? along : -1
        Layout.maximumHeight: upright ? along : Infinity
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText + ", " + root.toolTipSubText
        onClicked: root.expanded = !root.expanded
        Ring { visible: spot.ring; anchors.centerIn: parent; width: spot.dial; height: width; percent: Math.max(0, root.percent) }
        Cell { id: cell; visible: !spot.ring; anchors.centerIn: parent; height: Math.min(spot.room, spot.tile); width: height; percent: Math.max(0, root.percent); plugged: root.plugged }
    }

    fullRepresentation: Item {
        Layout.preferredWidth: 300
        Layout.minimumWidth: 300
        Layout.maximumWidth: 300
        Layout.preferredHeight: body.implicitHeight + 28
        Layout.minimumHeight: body.implicitHeight + 28
        Layout.maximumHeight: body.implicitHeight + 28
        ColumnLayout {
            id: body
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14 }
            spacing: 4
            Ring { visible: root.inUse; Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 150; Layout.preferredHeight: 150; Layout.topMargin: 6; thick: 13; percent: Math.max(0, root.percent); showSign: true }
            Cell { visible: !root.inUse; Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 140; Layout.preferredHeight: 140; Layout.topMargin: 8; percent: Math.max(0, root.percent); plugged: root.plugged }
            PC3.Label { visible: !root.inUse; Layout.topMargin: 16; Layout.alignment: Qt.AlignHCenter; text: i18n("%1%", root.percent); font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 2 }
            PC3.Label { Layout.topMargin: root.inUse ? 12 : 8; Layout.alignment: Qt.AlignHCenter; text: root.words; font.weight: Font.DemiBold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15 }
            PC3.Label { Layout.alignment: Qt.AlignHCenter; visible: text !== ""; text: root.timeText; color: Kirigami.Theme.disabledTextColor }
            // left out if KDE's battery part is missing
            Loader { Layout.fillWidth: true; Layout.topMargin: 10; visible: !!item && item.requests.length > 0; source: "Wakers.qml" }
            Rectangle {
                visible: root.modes.length > 0
                Layout.fillWidth: true
                Layout.topMargin: 6
                Layout.bottomMargin: 6
                implicitHeight: 62
                radius: 12
                color: Qt.alpha(Kirigami.Theme.textColor, 0.06)
                RowLayout {
                    anchors { fill: parent; margins: 3 }
                    spacing: 3
                    Repeater {
                        model: root.modes
                        T.AbstractButton {
                            id: pick
                            required property string modelData
                            readonly property bool on: root.mode === modelData
                            readonly property color ink: on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.preferredWidth: 1
                            hoverEnabled: true
                            focusPolicy: Qt.StrongFocus
                            text: modelData === "power-saver" ? i18n("Saver") : modelData === "balanced" ? i18n("Balanced") : i18n("Performance")
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: i18n("Power mode: %1", text)
                            Accessible.checked: on
                            onClicked: root.useMode(modelData)
                            Keys.onReturnPressed: clicked()
                            background: Rectangle {
                                radius: 10
                                color: pick.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, pick.down ? 0.18 : pick.hovered ? 0.11 : 0)
                                border.width: pick.visualFocus ? 2 : 0
                                border.color: Kirigami.Theme.textColor
                                Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                            }
                            contentItem: ColumnLayout {
                                spacing: 2
                                Kirigami.Icon { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 22; Layout.preferredHeight: 22; source: Qt.resolvedUrl("mode-" + pick.modelData + ".svg"); isMask: true; color: pick.ink }
                                PC3.Label { Layout.alignment: Qt.AlignHCenter; text: pick.text; font.weight: Font.DemiBold; font.pointSize: Kirigami.Theme.smallFont.pointSize; color: pick.ink }
                            }
                        }
                    }
                }
            }
            T.AbstractButton {
                id: go
                Layout.fillWidth: true
                implicitHeight: 42
                hoverEnabled: true
                text: i18n("Power settings")
                Accessible.name: text
                onClicked: { root.expanded = false; ds.connectSource("systemsettings kcm_powerdevilprofilesconfig") }
                background: Rectangle { radius: 10; color: Qt.alpha(Kirigami.Theme.textColor, go.down ? 0.18 : go.hovered ? 0.13 : 0.07); border.width: go.visualFocus ? 2 : 0; border.color: Kirigami.Theme.focusColor }
                contentItem: PC3.Label { text: go.text; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; font.weight: Font.DemiBold }
            }
        }
    }
}
