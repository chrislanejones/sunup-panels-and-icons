// Restyles two parts of KDE's system tray, which has no settings for them: its
// little arrow gets our grid icon and a slot as wide as the buttons beside it,
// and the box it opens shows three columns of tiles instead of a list. It looks
// for them on the taskbar. If a KDE update moves them, KDE's own look stays.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kitemmodels as KItemModels

Item {
    id: finder
    property Item near          // any item on the same taskbar
    property int tries: 0

    // the arrow is the item holding two arrow icons
    function arrows(item) { return Array.from(item.children).filter(c => c.source !== undefined && String(c.source).startsWith("arrow-") && c.isMask !== undefined) }
    function search(item, depth) {
        if (!item || depth > 30) return null
        if (item.iconSize !== undefined && arrows(item).length === 2) return item
        for (const child of item.children) {
            const found = search(child, depth + 1)
            if (found) return found
        }
        return null
    }
    function restyle() {
        const window = near ? near.Window.window : null
        const button = window ? search(window.contentItem, 0) : null
        if (!button) return false
        finder.arrow = button
        const step = Qt.binding(() => Math.round(finder.near.height * 0.8))
        button.Layout.preferredWidth = step
        button.Layout.minimumWidth = step
        for (const icon of arrows(button)) {
            icon.source = Qt.resolvedUrl("drawer.svg")
            icon.isMask = true
            icon.color = Qt.binding(() => Kirigami.Theme.textColor)
            icon.roundToIconSize = false
            // centred and as tall as the settings drawing, never wider than its slot
            icon.anchors.fill = undefined
            icon.anchors.centerIn = button
            icon.width = Qt.binding(() => Math.round(Math.min(button.width, Math.min(finder.near.height, 40) * 0.62)))
            icon.height = Qt.binding(() => icon.width)
        }
        // the tray itself, which knows the grid inside the box
        let tray = button.parent
        while (tray && tray.hiddenLayout === undefined) tray = tray.parent
        if (tray) finder.grid = tray.hiddenLayout
        if (tray && tray.hiddenModel) leaveOut(tray.hiddenModel)
        return true
    }

    property Item grid: null
    // Notifications live on the bell and sound on the Speaker and Microphone
    // tiles, so theirs are left out of the box. KDE's own parts keep running,
    // which pop-ups and the volume keys need.
    function leaveOut(list) {
        const was = list.filterRowCallback
        list.filterRowCallback = (row, parent) => {
            const all = list.sourceModel
            const id = all.data(all.index(row, 0, parent), all.KItemModels.KRoleNames.role("itemId"))
            return was(row, parent) && !["org.kde.plasma.notifications", "org.kde.plasma.volume", "org.kde.plasma.networkmanagement", "plasmashell_microphone", "org.kde.plasma.keyboardlayout", "org.kde.plasma.clipboard", "org.kde.plasma.battery"].includes(id)
        }
        list.invalidate()
    }
    property Item arrow: null
    readonly property int tileHeight: 96
    Component {
        id: back
        Rectangle {
            property Item tile
            readonly property bool current: finder.grid && finder.grid.currentIndex === tile.index
            anchors.fill: parent
            anchors.margins: 4
            z: -1
            radius: 14
            color: Qt.alpha(Kirigami.Theme.textColor, current ? 0.14 : 0.07)
            border.width: current ? 2 : 0
            border.color: Kirigami.Theme.highlightColor
        }
    }
    // icon on top, name underneath
    function tile(item) {
        const icon = item.iconContainer
        if (!icon || item.objectName === "ember-tile") return
        const row = icon.parent
        const label = row ? Array.from(row.children).find(c => c.maximumLineCount !== undefined) : null
        if (!label) return
        item.objectName = "ember-tile"
        back.createObject(item, { tile: item })
        icon.parent = item
        icon.anchors.horizontalCenter = item.horizontalCenter
        icon.anchors.top = item.top
        icon.anchors.topMargin = 18
        icon.width = 32
        icon.height = 32
        label.parent = item
        label.anchors.left = item.left
        label.anchors.right = item.right
        label.anchors.bottom = item.bottom
        label.anchors.margins = 9
        label.horizontalAlignment = Text.AlignHCenter
        label.font.pointSize = Kirigami.Theme.smallFont.pointSize
        label.font.weight = Font.DemiBold
    }
    function tiles() {
        if (!grid || !grid.contentItem) return
        if (grid.cellHeight !== tileHeight) {
            grid.cellWidth = Qt.binding(() => Math.floor(finder.grid.width / 3))
            grid.cellHeight = tileHeight
            grid.highlight = null
        }
        for (const child of grid.contentItem.children)
            if (child.item && child.item.iconContainer !== undefined) tile(child.item)
    }
    // items come and go while the box is open
    Timer { running: finder.grid !== null; interval: 300; repeat: true; triggeredOnStart: true; onTriggered: finder.tiles() }

    Timer {
        running: true; interval: 1500; repeat: true
        onTriggered: if (finder.restyle() || ++finder.tries === 20) { if (finder.tries === 20) console.warn("Ember: tray arrow not found, left as it is"); stop() }
    }
}
