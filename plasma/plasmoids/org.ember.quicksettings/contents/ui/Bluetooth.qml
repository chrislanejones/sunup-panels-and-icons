// Bluetooth devices that are already paired. Pairing a new one opens KDE's helper.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.bluezqt as BluezQt

ColumnLayout {
    id: page
    spacing: 4
    signal pair()
    property var trying: ({})     // devices being connected or disconnected
    readonly property var devices: BluezQt.Manager.devices.filter(d => d.paired).sort((a, b) => (b.connected - a.connected) || a.name.localeCompare(b.name))

    function toggle(device) {
        const mark = (v) => { const t = Object.assign({}, page.trying); t[device.address] = v; page.trying = t }
        mark("busy")
        const call = device.connected ? device.disconnectFromDevice() : device.connectToDevice()
        call.finished.connect(done => mark(done.error ? "failed" : ""))
    }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(48, Math.min(contentHeight, 360))
        clip: true
        spacing: 4
        model: page.devices
        boundsBehavior: Flickable.StopAtBounds
        PC3.ScrollBar.vertical: PC3.ScrollBar {}
        delegate: ListRow {
            required property var modelData
            readonly property string state_: page.trying[modelData.address] || ""
            width: ListView.view.width
            text: modelData.name
            glyph: "ember-network-bluetooth"
            on: modelData.connected
            note: state_ === "busy" ? i18n("Working…") : state_ === "failed" ? i18n("Could not connect. Is it on and nearby?")
                : modelData.connected ? (modelData.battery ? i18n("Connected, battery %1%", modelData.battery.percentage) : i18n("Connected. Click to disconnect")) : i18n("Paired")
            onClicked: page.toggle(modelData)
        }
        PC3.Label { anchors.centerIn: parent; visible: list.count === 0; text: i18n("No paired devices"); color: Kirigami.Theme.disabledTextColor }
    }
    ListRow { text: i18n("Pair a new device"); glyph: "list-add-symbolic"; onClicked: page.pair() }
}
