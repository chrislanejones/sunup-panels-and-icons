// SPDX-License-Identifier: GPL-3.0-or-later
// Labeled buttons for KDE's monitor picker (Meta+P, or plugging in a monitor).
// Only the picker uses this file. KDE keeps its own logic and does the
// switching; this changes how each choice looks and adds the 1-6 keys.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami

T.Button {
    id: b
    readonly property var words: ({
        "osd-shutd-laptop": ["Monitor only", "Laptop screen off"],
        "osd-shutd-screen": ["Laptop only", "Monitor off"],
        "osd-duplicate": ["Mirror", "Same on both"],
        "osd-sbs-left": ["Extend left", "Monitor on the left"],
        "osd-sbs-sright": ["Extend right", "Monitor on the right"],
        "dialog-cancel": ["Cancel", "Change nothing"],
        "configure": ["Display settings", ""]
    })
    readonly property var say: words[icon.name] || [text, ""]
    readonly property bool small: icon.name === "configure"
    readonly property bool stop: icon.name === "dialog-cancel"
    readonly property int number: b["index"] === undefined ? 0 : b["index"] + 1
    readonly property color ink: checked ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor

    implicitWidth: small ? title.implicitWidth + 32 : Math.max(168, lines.implicitWidth + 28)
    implicitHeight: small ? 40 : 210
    hoverEnabled: true
    Accessible.name: text || say[0]
    Component.onCompleted: if (small && !text) text = say[0]

    Shortcut { enabled: !b.small && b.number > 0 && b.number < 10; sequence: String(b.number); onActivated: b.clicked() }

    background: Rectangle {
        radius: b.small ? 10 : 14
        color: b.checked ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, b.down ? 0.18 : b.hovered ? 0.13 : 0.07)
        border.width: b.checked ? 0 : 1
        border.color: Qt.alpha(Kirigami.Theme.textColor, 0.16)
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
    contentItem: Item {
        Kirigami.Icon {
            visible: !b.small
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: b.stop ? 46 : 12 }
            width: b.stop ? 60 : 120
            height: width
            source: b.icon.name
            isMask: b.stop
            color: b.ink
            animated: false
        }
        Rectangle {
            visible: !b.small && b.number > 0
            anchors { left: parent.left; top: parent.top; margins: 10 }
            width: 24; height: 24; radius: 7
            color: Qt.alpha(b.ink, 0.13)
            Text { anchors.centerIn: parent; text: b.number; color: b.ink; font.family: Kirigami.Theme.smallFont.family; font.pointSize: Kirigami.Theme.smallFont.pointSize; font.weight: Font.DemiBold }
        }
        ColumnLayout {
            id: lines
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: b.small ? (parent.height - height) / 2 : 14 }
            spacing: 2
            Text { id: title; Layout.alignment: Qt.AlignHCenter; text: b.say[0]; textFormat: Text.PlainText; color: b.ink; font.family: Kirigami.Theme.defaultFont.family; font.pointSize: Kirigami.Theme.defaultFont.pointSize * (b.small ? 1 : 1.15); font.weight: Font.DemiBold }
            Text { Layout.alignment: Qt.AlignHCenter; visible: text !== ""; text: b.say[1]; color: b.ink; opacity: 0.85; font.family: Kirigami.Theme.smallFont.family; font.pointSize: Kirigami.Theme.smallFont.pointSize }
        }
    }
}
