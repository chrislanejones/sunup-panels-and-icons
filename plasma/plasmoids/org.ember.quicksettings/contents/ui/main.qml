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
    property int barHeight: 42   // the taskbar, which the bar stops above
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
        Binding { target: root; property: "barHeight"; value: spot.Window.window ? spot.Window.window.height : 42 }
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
        // It is a wide drawing, so it stays a little shorter than the battery beside it.
        Loader { active: !spot.upright; source: "TrayDrawer.qml"; onLoaded: item.near = spot }
        Kirigami.Icon { anchors.centerIn: parent; width: spot.upright ? spot.width : Math.round(Math.min(spot.height, 40) * 0.96); height: width; roundToIconSize: false; source: Plasmoid.icon; active: spot.containsMouse }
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
            Accessible.name: lv.tip + ", " + Math.round(value) + "%"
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
    }
    component Rule: Rectangle { Layout.fillWidth: true; Layout.leftMargin: 10; Layout.rightMargin: 10; Layout.preferredHeight: 1; color: Qt.alpha(Kirigami.Theme.textColor, 0.12) }
    component Card: Rectangle { Layout.fillWidth: true; radius: 12; color: Qt.alpha(Kirigami.Theme.textColor, 0.06) }

    fullRepresentation: Flickable {
        // a bar down the whole right side, like the notifications on the left
        readonly property int tall: Screen.height - root.barHeight - 16
        contentHeight: col.height + 16
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        // only when the screen is too short for it all, not over a pixel of rounding
        PC3.ScrollBar.vertical: PC3.ScrollBar { visible: contentHeight > height + 4 }
        Layout.preferredWidth: 400
        Layout.minimumWidth: 400
        Layout.preferredHeight: tall
        Layout.minimumHeight: tall
        Layout.maximumHeight: tall
        ColumnLayout {
            id: col
            x: 8; y: 8; width: parent.parent.width - 16
            // fill the bar, so the bottom row sits at the bottom
            height: Math.max(implicitHeight, parent.parent.height - 16)
            spacing: 8
            // keyboard layout, for those with more than one
            Loader {
                id: keys
                Layout.fillWidth: true
                visible: root.page === "" && status === Loader.Ready && item.many
                source: "KeyboardChip.qml"
                onLoaded: { item.live = Qt.binding(() => root.expanded); item.openList.connect(() => root.page = "keys") }
            }
            // a list, with the way back
            RowLayout {
                visible: root.page !== ""
                spacing: 6
                RoundButton { glyph: "go-previous-symbolic"; tip: i18n("Back"); onClicked: root.page = "" }
                PC3.Label { Layout.fillWidth: true; text: ({ wifi: i18n("Wi-Fi"), bt: i18n("Bluetooth"), spk: i18n("Speaker"), mic: i18n("Microphone"), night: i18n("Night light"), keys: i18n("Keyboard"), phone: i18n("KDE Connect"), cast: i18n("Cast screen") })[root.page] || ""; font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.15 }
                PC3.Switch {
                    visible: ["wifi", "bt", "night"].includes(root.page)
                    readonly property string what: root.page === "bt" || root.page === "night" ? root.page : "wifi"
                    Accessible.name: ({ wifi: i18n("Wi-Fi"), bt: i18n("Bluetooth"), night: i18n("Night light") })[what]
                    checked: root.s(what) === "on"
                    onToggled: root.toggle(what)
                }
                RoundButton { glyph: "settings-configure"; tip: i18n("More settings"); onClicked: root.open("systemsettings " + ({ wifi: "kcm_networkmanagement", bt: "kcm_bluetooth", spk: "kcm_pulseaudio", mic: "kcm_pulseaudio", night: "kcm_nightlight", keys: "kcm_keyboard", phone: "kcm_kdeconnect", cast: "kcm_kscreen" })[root.page]) }
            }
            Loader {
                Layout.fillWidth: true
                Layout.fillHeight: true
                visible: root.page !== ""
                active: root.page !== ""
                source: ({ wifi: "Wifi.qml", bt: "Bluetooth.qml", spk: "SpeakerPage.qml", mic: "MicPage.qml", night: "NightPage.qml", keys: "KeyboardPage.qml", phone: "ConnectPage.qml", cast: "CastPage.qml" })[root.page] || ""
                onLoaded: {
                    if (item.changed !== undefined) item.changed.connect(() => again.restart())
                    if (item.settings !== undefined) item.settings.connect(() => root.open("systemsettings kcm_networkmanagement"))
                }
            }

            GridLayout {
                visible: root.page === ""
                Layout.fillWidth: true
                columns: 2; columnSpacing: 8; rowSpacing: 8; uniformCellWidths: true
                Tile { glyph: "ember-network-wireless"; label: i18n("Wi-Fi"); state_: root.s("wifi"); note: on ? (root.st.ssid || "") : ""; onClicked: root.toggle("wifi"); more: i18n("Choose a network"); onOpenMore: root.page = "wifi" }
                Tile { glyph: "ember-network-bluetooth"; label: i18n("Bluetooth"); state_: root.s("bt"); note: on ? (root.st.btdev || "") : ""; onClicked: root.toggle("bt"); more: i18n("Choose a Bluetooth device"); onOpenMore: root.page = "bt" }
                // left out if KDE's volume part is missing
                Loader { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.preferredHeight: 62; source: "SoundTile.qml"; onLoaded: { item.changed.connect(() => again.restart()); item.openMore.connect(() => root.page = "spk") } }
                Loader { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.preferredHeight: 62; source: "SoundTile.qml"; onLoaded: { item.mic = true; item.changed.connect(() => again.restart()); item.openMore.connect(() => root.page = "mic") } }
                Tile { glyph: "ember-redshift-status-on"; label: i18n("Night light"); state_: root.s("night"); onClicked: root.toggle("night"); more: i18n("Night light settings"); onOpenMore: root.page = "night" }
                Tile { glyph: "ember-notifications-disabled"; label: i18n("Do not disturb"); state_: root.quiet ? "on" : "off"; onClicked: root.toggleQuiet() }
                Tile { glyph: "ember-network-flightmode-on"; label: i18n("Airplane mode"); state_: root.s("air"); onClicked: root.toggle("air") }
                Tile { glyph: "ember-battery-profile-powersave"; label: i18n("Power saver"); state_: root.s("saver"); onClicked: root.toggle("saver") }
                Loader { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.preferredHeight: 62; source: "ConnectTile.qml"; onLoaded: { item.live = Qt.binding(() => root.expanded); item.openMore.connect(() => root.page = "phone") } }
                Loader { Layout.fillWidth: true; Layout.preferredWidth: 1; Layout.preferredHeight: 62; source: "CastTile.qml"; onLoaded: { item.launch.connect(() => root.open("gnome-network-displays")); item.missing.connect(() => root.page = "cast") } }
                // the coffee cup, across both columns
                Loader { Layout.columnSpan: 2; Layout.fillWidth: true; Layout.preferredHeight: 62; visible: status === Loader.Ready; source: "AwakeTile.qml" }
            }
            ColumnLayout {
                visible: root.page === "" && (root.s("volume") !== "none" || root.s("brightness") !== "none")
                Layout.fillWidth: true
                spacing: 2
                Level { id: vol; what: "volume"; tip: i18n("Volume"); glyph: root.s("muted") === "on" ? "ember-audio-volume-muted" : "ember-audio-volume-high"; onIconClicked: root.set("mute", "toggle"); Component.onCompleted: root.volLevel = this }
                Level { id: bri; what: "brightness"; tip: i18n("Brightness"); glyph: "ember-brightness-high"; Component.onCompleted: root.briLevel = this }
            }
            // every setting is one line in the same shape
            Card {
                visible: root.page === ""
                radius: 16
                implicitHeight: lines.implicitHeight + 8
                ColumnLayout {
                    id: lines
                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 4 }
                    spacing: 0
                    SettingRow {
                        id: notices
                        visible: root.s("notices") !== "none"
                        glyph: Qt.resolvedUrl("bell-line.svg")
                        label: i18n("Notifications")
                        Segments { what: i18n("Notifications"); options: [["bar", i18n("Taskbar")], ["popup", i18n("Pop-up")]]; chosen: root.s("notices"); onPicked: key => root.set("notices", key) }
                    }
                    Rule {}
                    SettingRow {
                        glyph: "video-display-symbolic"
                        label: i18n("Display")
                        Pill { Layout.fillWidth: true; text: i18n("Display settings"); onClicked: root.open("systemsettings kcm_kscreen") }
                    }
                    Rule { visible: look.visible }
                    SettingRow {
                        id: look
                        visible: root.s("taskbar") !== "none"
                        glyph: Qt.resolvedUrl("taskbar-line.svg")
                        label: i18n("Taskbar")
                        Segments { what: i18n("Taskbar"); options: [["classic", i18n("Classic")], ["floating", i18n("Float")], ["compact", i18n("Thin")]]; chosen: root.s("taskbar"); onPicked: key => root.set("taskbar", key) }
                    }
                }
            }
            Card {
                visible: root.page === "" && media.item !== null && media.item.active
                implicitHeight: 60
                Loader { id: media; anchors.fill: parent; source: "Media.qml" }
            }
            Item { Layout.fillHeight: true; visible: root.page === "" }
            RowLayout {
                visible: root.page === ""
                Layout.fillWidth: true
                spacing: 2
                Ring { visible: root.s("charging") === "Discharging" && Number(root.s("battery")) < 100; Layout.leftMargin: 8; Layout.preferredWidth: 36; Layout.preferredHeight: 36; percent: Number(root.s("battery")) || 0 }
                Cell { visible: root.s("battery") !== "none" && !(root.s("charging") === "Discharging" && Number(root.s("battery")) < 100); Layout.leftMargin: 8; Layout.preferredWidth: 30; Layout.preferredHeight: 30; percent: Number(root.s("battery")) || 0; plugged: !["Discharging", "Unknown", "none"].includes(root.s("charging")) }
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
