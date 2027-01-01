import QtQuick
import org.kde.kirigami as Kirigami

// The regular battery, for taskbars too thin for a readable number.
Item {
    id: c
    property int percent: 0
    property bool charging: false
    readonly property bool low: percent <= 15 && !charging
    readonly property color ink: Kirigami.Theme.textColor
    implicitWidth: 24
    implicitHeight: 13
    Rectangle {
        id: shell
        width: c.width - 3; height: c.height; radius: 3.5
        color: "transparent"; border.width: 1.5; border.color: c.low ? Kirigami.Theme.negativeTextColor : c.ink
        Rectangle {
            x: 3; y: 3; height: parent.height - 6; radius: 1.5
            width: Math.max(1.5, (parent.width - 6) * Math.min(100, c.percent) / 100)
            color: c.low ? Kirigami.Theme.negativeTextColor : c.charging ? "#f2b01e" : c.ink
        }
    }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; x: c.width - 2; width: 2; height: c.height * 0.42; radius: 1; color: shell.border.color }
}
