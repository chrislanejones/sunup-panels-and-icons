// Mutes the microphone in use; amber while it is muted.
import org.kde.plasma.private.volume

RoundButton {
    readonly property var mic: PreferredDevice.source
    enabled: !!mic
    on: !!mic && mic.muted
    glyph: on ? "microphone-sensitivity-muted-symbolic" : "audio-input-microphone-symbolic"
    tip: on ? i18n("Unmute microphone") : i18n("Mute microphone")
    onClicked: if (mic) mic.muted = !mic.muted
}
