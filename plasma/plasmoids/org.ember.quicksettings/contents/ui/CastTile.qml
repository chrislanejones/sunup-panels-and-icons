// Casting the screen to a TV or monitor (Miracast), done by GNOME Network
// Displays, which also works on KDE.
import QtQuick
import org.kde.plasma.plasma5support as P5

Tile {
    id: tile
    property bool ready: false
    signal launch()
    signal missing()
    glyph: Qt.resolvedUrl("cast.svg")
    label: i18n("Cast screen")
    state_: "off"
    note: ready ? "Miracast" : i18n("Needs one more app")
    onClicked: if (ready) launch(); else missing()
    P5.DataSource {
        engine: "executable"
        connectedSources: ["sh -c 'command -v gnome-network-displays'"]
        interval: 15000
        onNewData: (source, data) => tile.ready = data["exit code"] === 0
    }
}
