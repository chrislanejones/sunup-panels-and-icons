// SPDX-License-Identifier: GPL-3.0-or-later
// Labeled buttons for KDE's monitor picker (Meta+P, or plugging in a monitor).
// Only the picker uses this file. KDE keeps its own logic and does the
// switching; this changes how each choice looks, adds the 1-5 keys,
// and puts Display settings and Cancel under the cards.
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
    readonly property bool stop: icon.name === "dialog-cancel"
    property bool moved: false   // Cancel, once it sits under the cards
    readonly property bool small: icon.name === "configure" || moved
    readonly property int number: icon.name === "configure" || stop || b["index"] === undefined ? 0 : b["index"] + 1
    readonly property color ink: checked ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor

    implicitWidth: small ? title.implicitWidth + 32 : Math.max(168, lines.implicitWidth + 28)
    implicitHeight: small ? 40 : 168   // the cards are square
    hoverEnabled: true
    // Tab and Shift+Tab go through the five cards, then the two buttons under
    // them. KDE picks whatever has focus, so Enter or Space chooses it.
    focusPolicy: Qt.TabFocus
    Accessible.description: say[1]
    Accessible.name: text || say[0]
    Component.onCompleted: {
        if (small && !text) text = say[0]
        if (stop) Qt.callLater(moveDown)
    }

    // Line up the footer with the five cards: Display settings under the first,
    // Cancel under the last. If KDE ever builds the picker differently, nothing
    // moves and Cancel stays a card.
    function moveDown() {
        const cards = b.parent
        const footer = cards && cards.parent ? Array.from(cards.parent.children).find(row => row !== cards && Array.from(row.children).some(c => c.icon && c.icon.name === "configure")) : null
        if (!footer) return
        const kids = Array.from(footer.children)
        const settings = kids.find(c => c.icon && c.icon.name === "configure")
        const others = kids.filter(c => c !== settings)
        const wide = b.width > 0 ? b.width : 168
        moved = true
        // moving an item out and back in puts it at the end of the row
        for (const item of others) { item.parent = cards; item.parent = footer }
        // KDE indents the label to make up for one button. There is one each side now.
        for (const label of others) label.Layout.leftMargin = 0
        b.parent = footer
        footer.Layout.leftMargin = 0
        footer.Layout.rightMargin = 0
        for (const button of [settings, b]) {
            button.Layout.preferredWidth = wide
            button.Layout.preferredHeight = 40
            button.Layout.fillWidth = false
        }
    }

    Shortcut { enabled: b.number > 0 && b.number < 10; sequence: String(b.number); onActivated: b.clicked() }

    background: Rectangle {
        radius: b.small ? 10 : 14
        color: b.checked ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, b.down ? 0.18 : b.hovered ? 0.13 : 0.07)
        readonly property bool ring: b.visualFocus   // only for the keyboard
        border.width: ring ? 3 : b.checked ? 0 : 1
        border.color: ring ? Kirigami.Theme.textColor : Qt.alpha(Kirigami.Theme.textColor, 0.16)
        Behavior on color { ColorAnimation { duration: Kirigami.Units.shortDuration } }
    }
    contentItem: Item {
        Kirigami.Icon {
            visible: !b.small
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: b.stop ? 34 : 2 }
            width: b.stop ? 60 : 120
            height: width
            source: b.icon.name
            isMask: b.stop
            color: b.ink
            animated: false
        }
        Rectangle {
            visible: b.number > 0
            anchors { left: parent.left; top: parent.top; margins: b.small ? 8 : 10 }
            width: 24; height: 24; radius: 7
            color: Qt.alpha(b.ink, 0.13)
            Text { anchors.centerIn: parent; text: b.number; color: b.ink; font.family: Kirigami.Theme.smallFont.family; font.pointSize: Kirigami.Theme.smallFont.pointSize; font.weight: Font.DemiBold }
        }
        ColumnLayout {
            id: lines
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: b.small ? (parent.height - height) / 2 : 12 }
            spacing: 2
            Text { id: title; Layout.alignment: Qt.AlignHCenter; text: b.say[0]; textFormat: Text.PlainText; color: b.ink; font.family: Kirigami.Theme.defaultFont.family; font.pointSize: Kirigami.Theme.defaultFont.pointSize * (b.small ? 1 : 1.15); font.weight: Font.DemiBold }
            Text { Layout.alignment: Qt.AlignHCenter; visible: !b.small && text !== ""; text: b.say[1]; color: b.ink; opacity: 0.85; font.family: Kirigami.Theme.smallFont.family; font.pointSize: Kirigami.Theme.smallFont.pointSize }
        }
    }
}
