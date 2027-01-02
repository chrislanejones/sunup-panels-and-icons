// A rounded button; amber when it is the main thing to do.
import QtQuick
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

T.AbstractButton {
    id: pill
    property bool main: false
    property color face: Qt.alpha(Kirigami.Theme.textColor, 0.12)
    implicitHeight: 34
    implicitWidth: word.implicitWidth + 28
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    opacity: enabled ? 1 : 0.45
    Accessible.name: text
    Keys.onReturnPressed: clicked()
    background: Rectangle {
        radius: 17
        color: pill.main ? Kirigami.Theme.highlightColor : pill.face
        opacity: pill.down ? 0.8 : pill.hovered ? 0.9 : 1
        border.width: pill.visualFocus ? 2 : 0
        border.color: Kirigami.Theme.textColor
    }
    contentItem: PC3.Label { id: word; text: pill.text; font.weight: Font.Bold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: pill.main ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
}
