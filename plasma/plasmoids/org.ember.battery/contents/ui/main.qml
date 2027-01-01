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
    Plasmoid.status: percent < 0 ? PlasmaCore.Types.HiddenStatus : (percent <= 15 && !charging ? PlasmaCore.Types.NeedsAttentionStatus : PlasmaCore.Types.ActiveStatus)
    toolTipMainText: percent < 0 ? i18n("No battery") : i18n("Battery %1%", percent)
    toolTipSubText: timeText !== "" ? words + ", " + timeText : words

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
    Timer { interval: root.expanded ? 4000 : 15000; repeat: true; running: true; triggeredOnStart: true; onTriggered: root.refresh() }

    compactRepresentation: MouseArea {
        id: spot
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        readonly property real room: (upright ? width : height) - 4
        // Under 28 the number is too small to read, so show the regular battery.
        readonly property bool ring: room >= 28
        // A little bigger than the icons beside it, because of the number inside.
        readonly property real dial: Math.round(Math.min(room, Math.max(30, room * 0.76)))
        readonly property real along: ring ? dial + 10 : 30
        Layout.minimumWidth: upright ? -1 : along
        Layout.maximumWidth: upright ? Infinity : along
        Layout.minimumHeight: upright ? along : -1
        Layout.maximumHeight: upright ? along : Infinity
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText + ", " + root.toolTipSubText
        onClicked: root.expanded = !root.expanded
        Ring { visible: spot.ring; anchors.centerIn: parent; width: spot.dial; height: width; percent: Math.max(0, root.percent); charging: root.charging }
        Cell { visible: !spot.ring; anchors.centerIn: parent; height: Math.max(10, Math.min(11, Math.round(spot.room * 0.5))); width: Math.round(height * 1.85); percent: Math.max(0, root.percent); charging: root.charging }
    }

    fullRepresentation: Item {
        Layout.preferredWidth: 300
        Layout.minimumWidth: 300
        Layout.maximumWidth: 300
        Layout.preferredHeight: 300
        Layout.minimumHeight: 300
        Layout.maximumHeight: 300
        ColumnLayout {
            anchors { fill: parent; margins: 14 }
            spacing: 4
            Ring { Layout.alignment: Qt.AlignHCenter; Layout.preferredWidth: 150; Layout.preferredHeight: 150; Layout.topMargin: 6; thick: 13; percent: Math.max(0, root.percent); charging: root.charging; showSign: true }
            PC3.Label { Layout.topMargin: 12; Layout.alignment: Qt.AlignHCenter; text: root.words; font.weight: Font.DemiBold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15 }
            PC3.Label { Layout.alignment: Qt.AlignHCenter; visible: text !== ""; text: root.timeText; color: Kirigami.Theme.disabledTextColor }
            Item { Layout.fillHeight: true }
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
