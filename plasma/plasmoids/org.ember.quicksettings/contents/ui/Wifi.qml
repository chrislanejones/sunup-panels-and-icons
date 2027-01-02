// Wi-Fi networks nearby. KDE's network service does the connecting, and keeps
// the passwords.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.networkmanagement as PlasmaNM

ColumnLayout {
    id: page
    spacing: 4
    property string asking       // the network waiting for its password
    signal settings()

    PlasmaNM.Handler { id: handler }
    PlasmaNM.NetworkModel { id: everything }
    PlasmaNM.AppletProxyModel { id: networks; sourceModel: everything }
    Timer { running: page.visible; interval: 10000; repeat: true; triggeredOnStart: true; onTriggered: handler.requestScan() }

    ListView {
        id: list
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(48, Math.min(contentHeight, 360))
        clip: true
        model: networks
        boundsBehavior: Flickable.StopAtBounds
        PC3.ScrollBar.vertical: PC3.ScrollBar {}
        delegate: Column {
            id: net
            required property var model
            readonly property bool wireless: model.Type === PlasmaNM.Enums.Wireless
            readonly property bool joined: model.ConnectionState === PlasmaNM.Enums.Activated
            readonly property bool busy: model.ConnectionState === PlasmaNM.Enums.Activating
            readonly property bool known: model.Uuid !== ""
            readonly property int sec: model.SecurityType
            readonly property bool needsPassword: sec === PlasmaNM.Enums.StaticWep || sec === PlasmaNM.Enums.WpaPsk || sec === PlasmaNM.Enums.Wpa2Psk || sec === PlasmaNM.Enums.SAE
            readonly property bool locked: sec !== PlasmaNM.Enums.NoneSecurity && sec !== PlasmaNM.Enums.UnknownSecurity
            width: ListView.view.width
            height: wireless ? implicitHeight : 0
            visible: wireless
            bottomPadding: 4
            spacing: 4
            function join() {
                if (joined || busy) handler.deactivateConnection(model.ConnectionPath, model.DevicePath)
                else if (known) handler.activateConnection(model.ConnectionPath, model.DevicePath, model.SpecificPath)
                else if (needsPassword) page.asking = page.asking === model.ItemUniqueName ? "" : model.ItemUniqueName
                else if (!locked) handler.addAndActivateConnection(model.DevicePath, model.SpecificPath)
                else page.settings()     // work and school networks need more than a password
            }
            ListRow {
                width: parent.width
                text: net.model.ItemUniqueName
                glyph: "ember-network-wireless"
                on: net.joined
                readonly property string strength: net.model.Signal > 66 ? i18n("strong signal") : net.model.Signal > 33 ? i18n("fair signal") : i18n("weak signal")
                note: net.busy ? i18n("Connecting…") : net.joined ? i18n("Connected, %1. Click to disconnect", strength) : (net.known ? i18n("Saved") : net.locked ? i18n("Needs a password") : i18n("Open, not protected")) + ", " + strength
                onClicked: net.join()
            }
            RowLayout {
                visible: page.asking === net.model.ItemUniqueName && !net.known
                width: parent.width
                PC3.TextField {
                    id: secret
                    Layout.fillWidth: true
                    echoMode: TextInput.Password
                    placeholderText: i18n("Password")
                    Accessible.name: i18n("Password for %1", net.model.ItemUniqueName)
                    onVisibleChanged: if (visible) forceActiveFocus(); else text = ""
                    onAccepted: send()
                    function send() {
                        if (text.length < 5) return
                        handler.addAndActivateConnection(net.model.DevicePath, net.model.SpecificPath, text)
                        page.asking = ""
                    }
                }
                PC3.Button { text: i18n("Connect"); enabled: secret.text.length >= 5; onClicked: secret.send() }
            }
        }
        PC3.Label { anchors.centerIn: parent; visible: list.contentHeight <= 0; text: i18n("No networks. Is Wi-Fi on?"); color: Kirigami.Theme.disabledTextColor }
    }
}
