// The coffee cup: keeps the computer awake while it is on. It also says when an
// app is keeping it awake. It lasts until pressed again or the desktop restarts.
import QtQuick
import org.kde.plasma.private.batterymonitor

Tile {
    id: cup
    readonly property var others: Array.from(control.requestedInhibitions).filter(r => r.allowed && r.reason !== "Coffee cup is on").map(r => r.prettyName || r.appName)
    glyph: Qt.resolvedUrl("cup.svg")
    label: i18n("Keep awake")
    state_: control.isManuallyInhibited ? "on" : "off"
    note: control.isManuallyInhibited ? i18n("Your computer will not sleep") : others.length ? i18n("%1 is keeping it awake", others.join(", ")) : ""
    onClicked: if (control.isManuallyInhibited) control.uninhibit(); else control.inhibit("Coffee cup is on")
    InhibitionControl { id: control }
}
