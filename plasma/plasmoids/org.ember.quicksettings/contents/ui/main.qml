import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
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
    property string page: ""     // "", wifi or bt: a list in place of the rest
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
    onExpandedChanged: { page = ""; if (root.expanded) root.refresh() }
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
        RoundButton { id: face; tip: lv.tip; plain: lv.what !== "volume"; onClicked: lv.iconClicked() }
        PC3.Slider {
            id: slider
            Layout.fillWidth: true
            from: lv.what === "brightness" ? 2 : 0; to: 100; stepSize: 1
            Accessible.name: lv.tip
            onMoved: send.restart()
            // a white knob and a clear track, so it can be seen on dark and light
            background: Rectangle {
                x: slider.leftPadding
                y: slider.topPadding + (slider.availableHeight - height) / 2
                width: slider.availableWidth; height: 6; radius: 3
                color: Qt.alpha(Kirigami.Theme.textColor, 0.18)
                Rectangle { x: slider.mirrored ? parent.width - width : 0; width: slider.position * parent.width; height: parent.height; radius: 3; color: Kirigami.Theme.highlightColor }
            }
            handle: Rectangle {
                x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                y: slider.topPadding + (slider.availableHeight - height) / 2
                implicitWidth: 18; implicitHeight: 18; radius: 9
                color: "white"
                border.width: slider.visualFocus ? 3 : 1
                border.color: slider.visualFocus ? Kirigami.Theme.highlightColor : Qt.rgba(0, 0, 0, 0.35)
                scale: slider.pressed ? 1.15 : 1
                Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration } }
            }
            Binding on value { when: !lv.busy; value: Number(root.s(lv.what)) || 0; restoreMode: Binding.RestoreNone }
            Timer { id: send; interval: 120; onTriggered: root.set(lv.what, Math.round(slider.value)) }
        }
        PC3.Label { text: Math.round(slider.value) + "%"; Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight; color: Kirigami.Theme.disabledTextColor }
    }
    component Card: Rectangle { Layout.fillWidth: true; radius: 12; color: Qt.alpha(Kirigami.Theme.textColor, 0.06) }

    fullRepresentation: Flickable {
        // as tall as what is in it, but never taller than the screen
        readonly property int tall: Math.min(col.implicitHeight + 16, Screen.height - 80)
        contentHeight: col.implicitHeight + 16
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        PC3.ScrollBar.vertical: PC3.ScrollBar {}
        Layout.preferredWidth: 400
        Layout.minimumWidth: 400
        Layout.preferredHeight: tall
        Layout.minimumHeight: tall
        Layout.maximumHeight: tall
        ColumnLayout {
            id: col
            x: 8; y: 8; width: parent.parent.width - 16
            spacing: 8
            // a list, with the way back
            RowLayout {
                visible: root.page !== ""
                spacing: 6
                RoundButton { glyph: "go-previous-symbolic"; tip: i18n("Back"); onClicked: root.page = "" }
                PC3.Label { Layout.fillWidth: true; text: root.page === "wifi" ? i18n("Wi-Fi") : i18n("Bluetooth"); font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15 }
                RoundButton { glyph: "settings-configure"; tip: i18n("More settings"); onClicked: root.open("systemsettings " + (root.page === "wifi" ? "kcm_networkmanagement" : "kcm_bluetooth")) }
            }
            Loader {
                Layout.fillWidth: true
                visible: root.page !== ""
                active: root.page !== ""
                source: root.page === "bt" ? "Bluetooth.qml" : "Wifi.qml"
                onLoaded: {
                    if (item.settings !== undefined) item.settings.connect(() => root.open("systemsettings kcm_networkmanagement"))
                    if (item.pair !== undefined) item.pair.connect(() => root.open("bluedevil-wizard"))
                }
            }

            GridLayout {
                visible: root.page === ""
                Layout.fillWidth: true
                columns: 2; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
                Tile { glyph: "ember-network-wireless"; label: i18n("Wi-Fi"); state_: root.s("wifi"); note: on ? (root.st.ssid || "") : ""; onClicked: root.toggle("wifi"); more: i18n("Choose a network"); onOpenMore: root.page = "wifi" }
                Tile { glyph: "ember-network-bluetooth"; label: i18n("Bluetooth"); state_: root.s("bt"); note: on ? (root.st.btdev || "") : ""; onClicked: root.toggle("bt"); more: i18n("Choose a Bluetooth device"); onOpenMore: root.page = "bt" }
                Tile { glyph: "ember-redshift-status-on"; label: i18n("Night light"); state_: root.s("night"); onClicked: root.toggle("night") }
                Tile { glyph: "ember-notifications-disabled"; label: i18n("Do not disturb"); state_: root.quiet ? "on" : "off"; onClicked: root.toggleQuiet() }
                Tile { glyph: "ember-network-flightmode-on"; label: i18n("Airplane mode"); state_: root.s("air"); onClicked: root.toggle("air") }
                Tile { glyph: "ember-battery-profile-powersave"; label: i18n("Power saver"); state_: root.s("saver"); onClicked: root.toggle("saver") }
            }
            Card {
                visible: root.page === "" && (root.s("volume") !== "none" || root.s("brightness") !== "none")
                implicitHeight: levels.implicitHeight + 12
                ColumnLayout {
                    id: levels
                    anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; leftMargin: 6; rightMargin: 12 }
                    spacing: 2
                    Level { id: vol; what: "volume"; tip: i18n("Volume"); glyph: root.s("muted") === "on" ? "ember-audio-volume-muted" : "ember-audio-volume-high"; onIconClicked: root.set("mute", "toggle"); Component.onCompleted: root.volLevel = this }
                    Level { id: bri; what: "brightness"; tip: i18n("Brightness"); glyph: "ember-brightness-high"; Component.onCompleted: root.briLevel = this }
                }
            }
            // speakers and microphones; left out if KDE's volume part is missing
            Loader { Layout.fillWidth: true; visible: root.page === "" && status === Loader.Ready; source: "Devices.qml"; onLoaded: item.switched.connect(() => again.restart()) }
            // where notifications show up
            Card {
                visible: root.page === "" && root.s("notices") !== "none"
                implicitHeight: 44
                RowLayout {
                    anchors { fill: parent; leftMargin: 14; rightMargin: 4 }
                    spacing: 4
                    PC3.Label { Layout.fillWidth: true; text: i18n("Notifications"); font.weight: Font.DemiBold }
                    Repeater {
                        model: [["bar", i18n("Taskbar")], ["popup", i18n("Pop-up")]]
                        T.AbstractButton {
                            id: pick
                            required property var modelData
                            readonly property bool on: root.s("notices") === modelData[0]
                            implicitHeight: 36
                            implicitWidth: 96
                            hoverEnabled: true
                            focusPolicy: Qt.StrongFocus
                            Accessible.role: Accessible.RadioButton
                            Accessible.name: i18n("Notifications: %1", modelData[1])
                            Accessible.checked: on
                            onClicked: root.set("notices", modelData[0])
                            Keys.onReturnPressed: clicked()
                            background: Rectangle {
                                radius: 10
                                color: pick.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, pick.hovered ? 0.11 : 0)
                                border.width: pick.visualFocus ? 2 : 0
                                border.color: Kirigami.Theme.textColor
                            }
                            contentItem: PC3.Label { text: pick.modelData[1]; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: pick.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
                        }
                    }
                }
            }
            Card {
                visible: root.page === "" && media.item !== null && media.item.active
                implicitHeight: 60
                Loader { id: media; anchors.fill: parent; source: "Media.qml" }
            }
            RowLayout {
                visible: root.page === ""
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
