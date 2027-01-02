// One network or device. Press it to open its options underneath.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

Rectangle {
    id: card
    property string glyph
    property string title
    property string note
    property string end          // a word at the right, such as "open"
    property bool current: false // connected: amber
    property bool opened: false
    default property alias options: inside.data
    signal pressed()
    readonly property color ink: current ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
    Layout.fillWidth: true
    implicitHeight: head.height + (opened ? inside.implicitHeight + 18 : 0)
    radius: 12
    color: Qt.alpha(Kirigami.Theme.textColor, head.hovered ? 0.11 : 0.07)
    clip: true
    Behavior on implicitHeight { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }

    T.AbstractButton {
        id: head
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: 52
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.name: card.title + (card.note ? ", " + card.note : "")
        onClicked: card.pressed()
        Keys.onReturnPressed: clicked()
        background: Rectangle { radius: 12; color: card.current ? Kirigami.Theme.highlightColor : "transparent"; border.width: head.visualFocus ? 2 : 0; border.color: Kirigami.Theme.textColor }
        contentItem: RowLayout {
            spacing: 12
            Kirigami.Icon { Layout.leftMargin: 14; Layout.preferredWidth: 22; Layout.preferredHeight: 22; source: card.glyph; isMask: true; color: card.ink }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                PC3.Label { Layout.fillWidth: true; text: card.title; textFormat: Text.PlainText; elide: Text.ElideRight; font.weight: Font.Bold; color: card.ink }
                PC3.Label { Layout.fillWidth: true; visible: text !== ""; text: card.note; textFormat: Text.PlainText; elide: Text.ElideRight; font.pointSize: Kirigami.Theme.smallFont.pointSize; opacity: 0.75; color: card.ink }
            }
            PC3.Label { Layout.rightMargin: 14; text: card.end; font.pointSize: Kirigami.Theme.smallFont.pointSize; opacity: 0.75; color: card.ink }
        }
    }
    ColumnLayout {
        id: inside
        visible: card.opened
        anchors { left: parent.left; right: parent.right; top: head.bottom; margins: 10; topMargin: 8 }
        spacing: 8
    }
}
