import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

T.AbstractButton {
    id: b
    property alias glyph: pic.source
    property string tip
    property bool on: false      // amber while it is switched on
    property bool plain: false   // only a picture: no hover or press
    property bool round: false   // a circle that is always filled, like the pill buttons
    Layout.preferredWidth: round ? 30 : 38
    Layout.preferredHeight: round ? 30 : 38
    implicitWidth: round ? 30 : 38
    implicitHeight: round ? 30 : 38
    hoverEnabled: !plain
    focusPolicy: plain ? Qt.NoFocus : Qt.StrongFocus
    opacity: enabled ? 1 : 0.4
    Accessible.name: tip
    PC3.ToolTip { text: b.tip; visible: b.hovered && b.tip !== "" }
    background: Rectangle {
        radius: b.round ? height / 2 : 10
        color: b.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, b.plain ? 0 : b.down ? 0.20 : b.hovered ? (b.round ? 0.17 : 0.10) : b.round ? 0.08 : 0)
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
        border.width: b.visualFocus ? 2 : 0
        border.color: Kirigami.Theme.focusColor
    }
    contentItem: Item { Kirigami.Icon { id: pic; anchors.centerIn: parent; width: b.round ? 17 : 20; height: width; isMask: true; color: b.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor } }
}
