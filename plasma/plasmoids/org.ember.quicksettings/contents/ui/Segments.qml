// A row of choices in one pill; the chosen one is amber.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

Rectangle {
    id: group
    property var options          // [key, words]
    property string chosen
    property string what          // read out before the words
    signal picked(string key)
    Layout.fillWidth: true
    implicitHeight: 34
    radius: 17
    color: Kirigami.Theme.backgroundColor
    RowLayout {
        anchors { fill: parent; margins: 3 }
        spacing: 2
        Repeater {
            model: group.options
            T.AbstractButton {
                id: pick
                required property var modelData
                readonly property bool on: group.chosen === modelData[0]
                Layout.fillWidth: true
                Layout.fillHeight: true
                Layout.preferredWidth: 1
                hoverEnabled: true
                focusPolicy: Qt.StrongFocus
                Accessible.role: Accessible.RadioButton
                Accessible.name: group.what + ": " + modelData[1]
                Accessible.checked: on
                onClicked: group.picked(modelData[0])
                Keys.onReturnPressed: clicked()
                background: Rectangle {
                    radius: height / 2
                    color: pick.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, pick.hovered ? 0.11 : 0)
                    border.width: pick.visualFocus ? 2 : 0
                    border.color: Kirigami.Theme.textColor
                    Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
                }
                contentItem: PC3.Label { text: pick.modelData[1]; font.weight: Font.Bold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter; color: pick.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
            }
        }
    }
}
