// Bluetooth: what is connected, what is paired, and what is nearby and can be
// paired. Put a new device in pairing mode and it shows up under Nearby.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.components as PC3
import org.kde.bluezqt as BluezQt

ColumnLayout {
    id: page
    spacing: 6
    property string open: ""
    property var state_: ({})     // by address: busy or failed
    readonly property var adapter: BluezQt.Manager.usableAdapter

    // search while the page is open
    function search() { if (adapter && !adapter.discovering) adapter.startDiscovery() }
    onAdapterChanged: search()
    Component.onCompleted: search()
    Component.onDestruction: if (adapter && adapter.discovering) adapter.stopDiscovery()

    function mark(address, what) { const all = Object.assign({}, state_); all[address] = what; state_ = all }
    function run(device, call, then) {
        const address = device.address
        mark(address, "busy")
        call.finished.connect(done => { page.mark(address, done.error ? "failed" : ""); if (!done.error && then) then() })
    }

    BluezQt.DevicesModel { id: everything }
    // 0 connected, 1 paired, 2 nearby
    component Group: KItemModels.KSortFilterProxyModel {
        id: group
        property int which
        sourceModel: everything
        sortRoleName: "Name"
        filterRowCallback: (row, parent) => {
            const d = everything.data(everything.index(row, 0, parent), everything.KItemModels.KRoleNames.role("Device"))
            if (!d) return false
            const at = d.connected ? 0 : d.paired ? 1 : 2
            // nearby things without a name of their own are left out
            if (at === 2 && d.name.replace(/-/g, ":") === d.address) return false
            return at === group.which
        }
    }

    component Thing: DeviceCard {
        id: item
        required property var model
        readonly property var device: model.Device
        readonly property string doing: page.state_[device.address] || ""
        property bool sure: false
        glyph: "ember-network-bluetooth"
        title: device.name
        current: device.connected
        note: doing === "busy" ? i18n("Working…") : doing === "failed" ? i18n("That did not work. Is it on and nearby?")
            : device.connected ? (device.battery ? i18n("Connected, battery %1%", device.battery.percentage) : i18n("Connected"))
            : device.paired ? i18n("Paired") : i18n("Ready to pair")
        opened: page.open === device.address
        onPressed: { page.open = opened ? "" : device.address; sure = false }

        RowLayout {
            visible: item.device.paired
            PC3.Label { Layout.fillWidth: true; text: i18n("Connect automatically"); font.weight: Font.DemiBold }
            PC3.Switch { Accessible.name: i18n("Let %1 connect automatically", item.title); checked: item.device.trusted; onToggled: item.device.trusted = checked }
        }
        RowLayout {
            spacing: 8
            Pill {
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                main: !item.device.connected
                enabled: item.doing !== "busy"
                text: item.device.connected ? i18n("Disconnect") : item.device.paired ? i18n("Connect") : i18n("Pair")
                onClicked: {
                    const d = item.device
                    if (d.connected) page.run(d, d.disconnectFromDevice())
                    else if (d.paired) page.run(d, d.connectToDevice())
                    // KDE asks for the code if the device wants one
                    else page.run(d, d.pair(), () => { d.trusted = true; page.run(d, d.connectToDevice()) })
                }
            }
            Pill {
                visible: item.device.paired
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: item.sure ? i18n("Really forget?") : i18n("Forget")
                onClicked: if (item.sure) { if (page.adapter) page.adapter.removeDevice(item.device); page.open = "" } else item.sure = true
            }
        }
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: lists.implicitHeight
        contentHeight: lists.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: lists
            width: parent.width
            spacing: 6
            Heading { visible: first.count > 0; text: i18n("Connected") }
            Repeater { id: first; model: Group { which: 0 } delegate: Thing {} }
            Heading { visible: second.count > 0; text: i18n("Saved") }
            Repeater { id: second; model: Group { which: 1 } delegate: Thing {} }
            Heading { text: page.adapter ? i18n("Nearby · searching") : i18n("Bluetooth is off") }
            Repeater { id: third; model: Group { which: 2 } delegate: Thing {} }
            PC3.Label { visible: !!page.adapter && third.count === 0; Layout.fillWidth: true; Layout.margins: 10; wrapMode: Text.Wrap; text: i18n("Put your device in pairing mode and it will appear here."); color: Kirigami.Theme.disabledTextColor }
        }
    }
}
