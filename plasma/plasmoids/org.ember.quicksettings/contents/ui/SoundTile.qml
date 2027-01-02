// Speaker or Microphone: press to mute or unmute, the arrow picks the device.
// Amber while sound is getting through.
import QtQuick
import org.kde.plasma.private.volume

Tile {
    id: sound
    property bool mic: false
    readonly property var device: mic ? PreferredDevice.source : PreferredDevice.sink
    signal changed()
    glyph: mic ? (on ? "audio-input-microphone-symbolic" : "microphone-sensitivity-muted-symbolic") : (on ? "ember-audio-volume-high" : "ember-audio-volume-muted")
    label: mic ? i18n("Microphone") : i18n("Speaker")
    state_: !device ? "none" : device.muted ? "off" : "on"
    note: !device ? "" : device.muted ? i18n("Muted") : device.ports.length && device.activePortIndex >= 0 ? device.ports[device.activePortIndex].description : device.description
    more: mic ? i18n("Choose a microphone") : i18n("Choose a speaker")
    onClicked: if (device) { device.muted = !device.muted; changed() }
}
