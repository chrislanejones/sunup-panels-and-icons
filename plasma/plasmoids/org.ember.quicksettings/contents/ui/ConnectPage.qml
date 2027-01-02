// KDE Connect devices: connected, saved, and nearby ones you can pair.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

ColumnLayout {
    id: page
    spacing: 6
    property string open: ""
    ConnectList { id: link; live: page.visible }
    Component.onCompleted: link.search()

    component Device: DeviceCard {
        id: card
        required property var modelData
        property bool sure: false
        glyph: Qt.resolvedUrl("phone.svg")
        title: modelData.name
        current: modelData.paired && modelData.reachable
        note: modelData.paired ? (modelData.reachable ? i18n("Connected") : i18n("Not here right now")) : i18n("Ready to pair")
        opened: page.open === modelData.id
        onPressed: { page.open = opened ? "" : modelData.id; sure = false }
        PC3.Label {
            visible: !card.modelData.paired
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: i18n("Press Pair, then accept on the other device.")
            color: Kirigami.Theme.disabledTextColor
        }
        RowLayout {
            spacing: 8
            Pill { visible: !card.modelData.paired; Layout.fillWidth: true; main: true; text: i18n("Pair"); onClicked: link.run("pair", card.modelData.id) }
            Pill { visible: card.current; Layout.fillWidth: true; Layout.preferredWidth: 1; main: true; text: i18n("Ring it"); onClicked: link.run("ring", card.modelData.id) }
            Pill {
                visible: card.modelData.paired
                Layout.fillWidth: true
                Layout.preferredWidth: 1
                text: card.sure ? i18n("Really unpair?") : i18n("Unpair")
                onClicked: if (card.sure) { link.run("unpair", card.modelData.id); page.open = "" } else card.sure = true
            }
        }
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: lists.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: lists
            width: parent.width
            spacing: 6
            Heading { visible: first.count > 0; text: i18n("Connected") }
            Repeater { id: first; model: link.devices.filter(d => d.paired && d.reachable); delegate: Device {} }
            Heading { visible: second.count > 0; text: i18n("Saved") }
            Repeater { id: second; model: link.devices.filter(d => d.paired && !d.reachable); delegate: Device {} }
            Heading { text: i18n("Nearby") }
            Repeater { id: third; model: link.devices.filter(d => !d.paired && d.reachable); delegate: Device {} }
            PC3.Label { visible: third.count === 0; Layout.fillWidth: true; Layout.margins: 10; wrapMode: Text.Wrap; color: Kirigami.Theme.disabledTextColor; text: i18n("Open KDE Connect on your phone, on the same Wi-Fi, and it will appear here.") }
            Pill { Layout.alignment: Qt.AlignHCenter; text: i18n("Search again"); onClicked: link.search() }
        }
    }
}
