// KDE's style setup looks for this one before it opens the picker.
import QtQuick
import QtQuick.Templates as T
T.ToolTip {
    id: tip
    implicitWidth: label.implicitWidth + 20
    implicitHeight: label.implicitHeight + 12
    contentItem: Text { id: label; text: tip.text; color: "#f2f3f5"; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
    background: Rectangle { radius: 8; color: "#292c33" }
}
