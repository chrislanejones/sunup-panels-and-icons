import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasmoid
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.core as PlasmaCore
import org.kde.notificationmanager as NM

PlasmoidItem {
    id: root
    property var st: ({})
    readonly property string helper: Qt.resolvedUrl("../code/ember-ctl.sh").toString().replace(/^file:\/\//, "")
    function s(k) { return st[k] === undefined ? "none" : st[k] }
    function sh(cmd) { ds.connectSource(cmd) }
    function quoted(x) { return "'" + String(x).replace(/'/g, "'\\''") + "'" }
    function refresh() { sh("bash " + quoted(helper) + " state") }
    function set(what, value) {
        const c = Object.assign({}, st); c[what] = String(value); st = c
        sh("bash " + quoted(helper) + " set " + what + " " + value)
        again.restart()
    }
    function toggle(what) { set(what, s(what) === "on" ? "off" : "on") }
    function open(cmd) { root.expanded = false; sh(cmd) }

    Plasmoid.icon: "ember-quick-settings-symbolic"
    toolTipMainText: i18n("Quick settings")
    toolTipSubText: s("battery") === "none" ? i18n("Wi-Fi, sound, brightness and more") : i18n("Battery %1%", s("battery"))
    switchWidth: Kirigami.Units.gridUnit * 12
    switchHeight: Kirigami.Units.gridUnit * 12

    compactRepresentation: MouseArea {
        id: spot
        readonly property bool upright: Plasmoid.formFactor === PlasmaCore.Types.Vertical
        // Same step as the tray icons beside it.
        Layout.minimumWidth: upright ? -1 : Math.round(height * 0.8)
        Layout.maximumWidth: upright ? Infinity : Math.round(height * 0.8)
        Layout.minimumHeight: upright ? Math.round(width * 0.8) : -1
        Layout.maximumHeight: upright ? Math.round(width * 0.8) : Infinity
        hoverEnabled: true
        Accessible.role: Accessible.Button
        Accessible.name: root.toolTipMainText
        onClicked: root.expanded = !root.expanded
        Kirigami.Icon { anchors.centerIn: parent; width: spot.upright ? spot.width : spot.height; height: width; source: Plasmoid.icon; active: spot.containsMouse }
    }

    P5.DataSource {
        id: ds
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            if (!source.endsWith(" state") || data["exit code"] !== 0) return
            const o = {}
            for (const line of (data["stdout"] || "").split("\n")) {
                const i = line.indexOf("=")
                if (i > 0) o[line.slice(0, i)] = line.slice(i + 1)
            }
            root.st = o
        }
    }
    NM.Settings { id: notif }
    readonly property bool quiet: { const d = notif.notificationsInhibitedUntil; return !isNaN(d.getTime()) && d.getTime() > Date.now() }
    function toggleQuiet() {
        if (quiet) { notif.notificationsInhibitedUntil = undefined }
        else { const d = new Date(); d.setFullYear(d.getFullYear() + 1); notif.notificationsInhibitedUntil = d }
        notif.save()
    }

    Timer { id: again; interval: 900; onTriggered: root.refresh() }
    Timer { interval: 4000; repeat: true; running: root.expanded; onTriggered: if (!again.running && !(root.volLevel?.busy) && !(root.briLevel?.busy)) root.refresh() }
    onExpandedChanged: if (root.expanded) root.refresh()
    Component.onCompleted: refresh()

    component Level: RowLayout {
        id: lv
        property string what
        property string tip
        property alias glyph: face.glyph
        readonly property bool busy: slider.pressed || send.running
        signal iconClicked()
        visible: root.s(what) !== "none"
        spacing: 10
        RoundButton { id: face; tip: lv.tip; onClicked: lv.iconClicked() }
        PC3.Slider {
            id: slider
            Layout.fillWidth: true
            from: lv.what === "brightness" ? 2 : 0; to: 100; stepSize: 1
            Accessible.name: lv.tip
            onMoved: send.restart()
            Binding on value { when: !lv.busy; value: Number(root.s(lv.what)) || 0; restoreMode: Binding.RestoreNone }
            Timer { id: send; interval: 120; onTriggered: root.set(lv.what, Math.round(slider.value)) }
        }
        PC3.Label { text: Math.round(slider.value) + "%"; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight; color: Kirigami.Theme.disabledTextColor }
    }
    component Card: Rectangle { Layout.fillWidth: true; radius: 12; color: Qt.alpha(Kirigami.Theme.textColor, 0.06) }

    fullRepresentation: Item {
        Layout.preferredWidth: 400
        Layout.minimumWidth: 400
        Layout.preferredHeight: col.implicitHeight + 16
        Layout.minimumHeight: col.implicitHeight + 16
        Layout.maximumHeight: col.implicitHeight + 16
        ColumnLayout {
            id: col
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 8 }
            spacing: 8
            GridLayout {
                Layout.fillWidth: true
                columns: 2; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
                Tile { glyph: "network-wireless-symbolic"; label: i18n("Wi-Fi"); state_: root.s("wifi"); note: on ? (root.st.ssid || "") : ""; onClicked: root.toggle("wifi") }
                Tile { glyph: "network-bluetooth-symbolic"; label: i18n("Bluetooth"); state_: root.s("bt"); note: on ? (root.st.btdev || "") : ""; onClicked: root.toggle("bt") }
                Tile { glyph: "redshift-status-on-symbolic"; label: i18n("Night light"); state_: root.s("night"); onClicked: root.toggle("night") }
                Tile { glyph: "notifications-disabled-symbolic"; label: i18n("Do not disturb"); state_: root.quiet ? "on" : "off"; onClicked: root.toggleQuiet() }
                Tile { glyph: "network-flightmode-on-symbolic"; label: i18n("Airplane mode"); state_: root.s("air"); onClicked: root.toggle("air") }
                Tile { glyph: "battery-profile-powersave-symbolic"; label: i18n("Power saver"); state_: root.s("saver"); onClicked: root.toggle("saver") }
            }
            Card {
                visible: vol.visible || bri.visible
                implicitHeight: levels.implicitHeight + 12
                ColumnLayout {
                    id: levels
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 6; rightMargin: 12 }
                    spacing: 2
                    Level { id: vol; what: "volume"; tip: i18n("Volume"); glyph: root.s("muted") === "on" ? "audio-volume-muted-symbolic" : "audio-volume-high-symbolic"; onIconClicked: root.set("mute", "toggle"); Component.onCompleted: root.volLevel = this }
                    Level { id: bri; what: "brightness"; tip: i18n("Brightness"); glyph: "brightness-high-symbolic"; Component.onCompleted: root.briLevel = this }
                }
            }
            Card {
                visible: media.item !== null && media.item.active
                implicitHeight: 60
                Loader { id: media; anchors.fill: parent; source: "Media.qml" }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 2
                Ring { visible: root.s("charging") === "Discharging" && Number(root.s("battery")) < 100; Layout.leftMargin: 8; Layout.preferredWidth: 36; Layout.preferredHeight: 36; percent: Number(root.s("battery")) || 0 }
                Cell { visible: root.s("battery") !== "none" && !(root.s("charging") === "Discharging" && Number(root.s("battery")) < 100); Layout.leftMargin: 10; Layout.preferredWidth: 30; Layout.preferredHeight: 16; percent: Number(root.s("battery")) || 0; plugged: !["Discharging", "Unknown", "none"].includes(root.s("charging")) }
                PC3.Label { visible: root.s("battery") !== "none"; Layout.leftMargin: 10; text: root.s("charging") === "Charging" ? i18n("%1%, charging", root.s("battery")) : root.s("charging") === "Discharging" && Number(root.s("battery")) < 100 ? i18n("Battery") : i18n("%1%", root.s("battery")) }
                Item { Layout.fillWidth: true }
                RoundButton { glyph: "view-fullscreen-symbolic"; tip: i18n("Take a screenshot"); onClicked: root.open("spectacle") }
                RoundButton { glyph: "settings-configure"; tip: i18n("System Settings"); onClicked: root.open("systemsettings") }
                RoundButton { glyph: "system-shutdown-symbolic"; tip: i18n("Power off, restart or log out"); onClicked: root.open("busctl --user call org.kde.LogoutPrompt /LogoutPrompt org.kde.LogoutPrompt promptAll") }
            }
        }
    }
    property var volLevel: null
    property var briLevel: null
}
