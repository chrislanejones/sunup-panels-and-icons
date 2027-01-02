import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

T.AbstractButton {
    id: tile
    property string state_: "none"
    property string label
    property string note
    property alias glyph: pic.source
    property string more     // set to add an arrow that opens a list
    signal openMore()
    readonly property bool on: state_ === "on"
    readonly property color fg: on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
    Layout.fillWidth: true
    Layout.preferredHeight: 62
    implicitWidth: 160
    implicitHeight: 62
    enabled: state_ !== "none"
    opacity: enabled ? 1 : 0.45
    hoverEnabled: true
    scale: down ? 0.97 : 1
    Behavior on scale { NumberAnimation { duration: Kirigami.Units.shortDuration; easing.type: Easing.OutCubic } }
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: on
    background: Rectangle {
        radius: 12
        color: tile.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, tile.hovered ? 0.13 : 0.075)
        border.width: tile.visualFocus ? 2 : 0
        border.color: Kirigami.Theme.textColor
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
    contentItem: RowLayout {
        spacing: 12
        Kirigami.Icon { id: pic; Layout.leftMargin: 14; Layout.preferredWidth: 22; Layout.preferredHeight: 22; isMask: true; color: tile.fg }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.rightMargin: 8
            spacing: 0
            PC3.Label { Layout.fillWidth: true; text: tile.label; color: tile.fg; font.weight: Font.DemiBold; elide: Text.ElideRight }
            PC3.Label { Layout.fillWidth: true; visible: text !== ""; text: tile.note; textFormat: Text.PlainText; color: tile.fg; opacity: 0.8; font.pointSize: Kirigami.Theme.smallFont.pointSize; elide: Text.ElideRight }
        }
        T.AbstractButton {
            id: arrow
            visible: tile.more !== ""
            Layout.preferredWidth: 38
            Layout.fillHeight: true
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.name: tile.more
            onClicked: tile.openMore()
            Keys.onReturnPressed: clicked()
            background: Rectangle {
                radius: 12
                color: Qt.alpha(tile.fg, arrow.down ? 0.22 : arrow.hovered ? 0.14 : 0)
                border.width: arrow.visualFocus ? 2 : 0
                border.color: tile.fg
                Rectangle { anchors { left: parent.left; verticalCenter: parent.verticalCenter } width: 1; height: parent.height - 24; color: Qt.alpha(tile.fg, 0.25) }
            }
            contentItem: Item { Kirigami.Icon { anchors.centerIn: parent; width: 18; height: 18; source: "go-next-symbolic"; isMask: true; color: tile.fg } }
        }
    }
}
