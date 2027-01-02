// Wi-Fi networks: the one you are on, the ones you have saved, and what else is
// nearby. KDE's network service does the connecting and keeps the passwords.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels
import org.kde.plasma.components as PC3
import org.kde.plasma.networkmanagement as PlasmaNM
import org.kde.plasma.plasma5support as P5

ColumnLayout {
    id: page
    spacing: 6
    property string open: ""      // the card showing its options
    property var automatic: ({})  // by saved network: does it connect by itself
    signal settings()

    PlasmaNM.Handler { id: handler }
    PlasmaNM.NetworkModel { id: everything }
    PlasmaNM.AppletProxyModel { id: networks; sourceModel: everything }
    Timer { running: page.visible; interval: 10000; repeat: true; triggeredOnStart: true; onTriggered: handler.requestScan() }

    // "connect automatically" is read and set with nmcli, which needs no password
    P5.DataSource {
        id: nm
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            const m = source.match(/^nmcli -g connection.autoconnect connection show uuid ([0-9a-f-]+)$/)
            if (!m) return
            const all = Object.assign({}, page.automatic)
            all[m[1]] = String(data["stdout"]).trim() === "yes"
            page.automatic = all
        }
    }
    function ask(uuid) { if (/^[0-9a-f-]+$/.test(uuid)) nm.connectSource("nmcli -g connection.autoconnect connection show uuid " + uuid) }
    function setAutomatic(uuid, yes) {
        if (!/^[0-9a-f-]+$/.test(uuid)) return
        const all = Object.assign({}, automatic); all[uuid] = yes; automatic = all
        nm.connectSource("nmcli connection modify uuid " + uuid + " connection.autoconnect " + (yes ? "yes" : "no"))
    }

    // 0 connected, 1 saved, 2 nearby
    component Group: KItemModels.KSortFilterProxyModel {
        id: group
        property int which
        sourceModel: networks
        filterRowCallback: (row, parent) => {
            const idx = networks.index(row, 0, parent), role = n => networks.data(idx, networks.KItemModels.KRoleNames.role(n))
            if (role("Type") !== PlasmaNM.Enums.Wireless) return false
            const on = role("ConnectionState") === PlasmaNM.Enums.Activated || role("ConnectionState") === PlasmaNM.Enums.Activating
            return (on ? 0 : role("Uuid") !== "" ? 1 : 2) === group.which
        }
    }

    component Network: DeviceCard {
        id: net
        required property var model
        readonly property bool joined: model.ConnectionState === PlasmaNM.Enums.Activated
        readonly property bool busy: model.ConnectionState === PlasmaNM.Enums.Activating
        readonly property bool known: model.Uuid !== ""
        readonly property int sec: model.SecurityType
        readonly property bool needsPassword: sec === PlasmaNM.Enums.StaticWep || sec === PlasmaNM.Enums.WpaPsk || sec === PlasmaNM.Enums.Wpa2Psk || sec === PlasmaNM.Enums.SAE
        readonly property bool locked: sec !== PlasmaNM.Enums.NoneSecurity && sec !== PlasmaNM.Enums.UnknownSecurity
        readonly property string strength: model.Signal > 66 ? i18n("strong signal") : model.Signal > 33 ? i18n("fair signal") : i18n("weak signal")
        property bool sure: false
        glyph: "ember-network-wireless"
        title: model.ItemUniqueName
        current: joined || busy
        note: busy ? i18n("Connecting…") : joined ? i18n("Connected, %1", strength) : strength
        end: known || joined ? "" : locked ? i18n("locked") : i18n("open")
        opened: page.open === model.ItemUniqueName
        onPressed: { page.open = opened ? "" : model.ItemUniqueName; sure = false; if (known && page.open !== "") page.ask(model.Uuid) }

        RowLayout {
            visible: net.known
            PC3.Label { Layout.fillWidth: true; text: i18n("Connect automatically"); font.weight: Font.DemiBold }
            PC3.Switch {
                Accessible.name: i18n("Connect to %1 automatically", net.title)
                checked: page.automatic[net.model.Uuid] === true
                enabled: page.automatic[net.model.Uuid] !== undefined
                onToggled: page.setAutomatic(net.model.Uuid, checked)
            }
        }
        PC3.TextField {
            id: secret
            visible: !net.known && net.needsPassword
            Layout.fillWidth: true
            echoMode: TextInput.Password
            placeholderText: i18n("Password")
            Accessible.name: i18n("Password for %1", net.title)
            onVisibleChanged: if (!visible) text = ""
            onAccepted: join.clicked()
        }
        RowLayout {
            spacing: 8
            Pill {
                id: join
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                main: !net.current
                text: net.current ? i18n("Disconnect") : i18n("Connect")
                enabled: net.current || net.known || !net.needsPassword || secret.text.length >= 5
                onClicked: {
                    if (!enabled) return
                    if (net.current) handler.deactivateConnection(net.model.ConnectionPath, net.model.DevicePath)
                    else if (net.known) handler.activateConnection(net.model.ConnectionPath, net.model.DevicePath, net.model.SpecificPath)
                    else if (net.needsPassword) handler.addAndActivateConnection(net.model.DevicePath, net.model.SpecificPath, secret.text)
                    else if (!net.locked) handler.addAndActivateConnection(net.model.DevicePath, net.model.SpecificPath)
                    else page.settings()     // work and school networks need more than a password
                    page.open = ""
                }
            }
            Pill {
                visible: net.known
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: net.sure ? i18n("Really forget?") : i18n("Forget")
                onClicked: if (net.sure) { handler.removeConnection(net.model.ConnectionPath); page.open = "" } else net.sure = true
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
            Repeater { id: first; model: Group { which: 0 } delegate: Network {} }
            Heading { visible: second.count > 0; text: i18n("Saved") }
            Repeater { id: second; model: Group { which: 1 } delegate: Network {} }
            Heading { visible: third.count > 0; text: i18n("Nearby") }
            Repeater { id: third; model: Group { which: 2 } delegate: Network {} }
            PC3.Label { visible: first.count + second.count + third.count === 0; Layout.margins: 10; text: i18n("No networks. Is Wi-Fi on?"); color: Kirigami.Theme.disabledTextColor }
        }
    }
}
