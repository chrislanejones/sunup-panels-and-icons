// What casting needs before it can work.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

ColumnLayout {
    spacing: 8
    PC3.Label { Layout.fillWidth: true; Layout.margins: 10; wrapMode: Text.Wrap; text: i18n("Casting uses the free app GNOME Network Displays. Install it once, from Discover or with this command:") }
    PC3.TextField { Layout.fillWidth: true; readOnly: true; selectByMouse: true; text: "sudo pacman -S gnome-network-displays"; Accessible.name: i18n("Install command") }
    PC3.Label { Layout.fillWidth: true; Layout.margins: 10; wrapMode: Text.Wrap; color: Kirigami.Theme.disabledTextColor; text: i18n("Then this tile opens it. Put the TV or monitor in screen-mirroring mode first.") }
    Item { Layout.fillHeight: true }
}
