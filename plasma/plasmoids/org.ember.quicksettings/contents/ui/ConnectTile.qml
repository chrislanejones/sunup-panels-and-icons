// KDE Connect: amber while a paired phone or computer is here.
import QtQuick

Tile {
    id: tile
    property bool live: false
    readonly property var here: link.devices.filter(d => d.paired && d.reachable)
    glyph: Qt.resolvedUrl("phone.svg")
    label: i18n("KDE Connect")
    state_: here.length ? "on" : "off"
    note: here.length ? here.map(d => d.name).join(", ") : ""
    more: i18n("Choose a device")
    onClicked: openMore()
    ConnectList { id: link; live: tile.live }
}
