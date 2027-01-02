// One network or device: icon, name and a few words; amber when connected.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

T.AbstractButton {
    id: row
    property bool on: false
    property string note
    property string glyph
    readonly property color ink: on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor
    Layout.fillWidth: true
    implicitHeight: 48
    hoverEnabled: true
    focusPolicy: Qt.StrongFocus
    Accessible.name: note ? text + ", " + note : text
    Keys.onReturnPressed: clicked()
    background: Rectangle {
        radius: 10
        color: row.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, row.down ? 0.18 : row.hovered ? 0.12 : 0.06)
        border.width: row.visualFocus ? 2 : 0
        border.color: Kirigami.Theme.textColor
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
    contentItem: RowLayout {
        spacing: 10
        Kirigami.Icon { Layout.leftMargin: 10; Layout.preferredWidth: 22; Layout.preferredHeight: 22; source: row.glyph; isMask: true; color: row.ink }
        ColumnLayout {
            Layout.fillWidth: true
            Layout.rightMargin: 10
            spacing: 0
            PC3.Label { Layout.fillWidth: true; text: row.text; textFormat: Text.PlainText; elide: Text.ElideRight; font.weight: Font.DemiBold; color: row.ink }
            PC3.Label { Layout.fillWidth: true; visible: text !== ""; text: row.note; textFormat: Text.PlainText; elide: Text.ElideRight; font.pointSize: Kirigami.Theme.smallFont.pointSize; opacity: 0.75; color: row.ink }
        }
    }
}
