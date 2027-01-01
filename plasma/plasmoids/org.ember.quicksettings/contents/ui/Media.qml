import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.private.mpris as Mpris

Item {
    id: media
    readonly property var player: model.currentPlayer
    readonly property bool active: !!player && (player.track || "") !== ""
    implicitHeight: 60
    Mpris.Mpris2Model { id: model }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 4
        spacing: 12
        Item {
            Layout.preferredWidth: 42
            Layout.preferredHeight: 42
            Image {
                id: art
                anchors.fill: parent
                source: media.active ? (media.player.artUrl || "") : ""
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                sourceSize.width: 128
            }
            Kirigami.Icon {
                anchors.fill: parent
                visible: art.status !== Image.Ready
                source: media.active ? (media.player.iconName || "audio-x-generic") : "audio-x-generic"
            }
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1
            PC3.Label { Layout.fillWidth: true; text: media.active ? media.player.track : ""; textFormat: Text.PlainText; elide: Text.ElideRight; font.weight: Font.Medium }
            PC3.Label { Layout.fillWidth: true; text: media.active ? (media.player.artist || media.player.identity || "") : ""; textFormat: Text.PlainText; elide: Text.ElideRight; font.pointSize: Kirigami.Theme.smallFont.pointSize; color: Kirigami.Theme.disabledTextColor }
        }
        RoundButton { glyph: "media-skip-backward"; tip: i18n("Previous"); enabled: media.active && media.player.canGoPrevious; onClicked: media.player.Previous() }
        RoundButton {
            readonly property bool playing: media.active && media.player.playbackStatus === Mpris.PlaybackStatus.Playing
            glyph: playing ? "media-playback-pause" : "media-playback-start"; tip: playing ? i18n("Pause") : i18n("Play")
            enabled: media.active; onClicked: media.player.PlayPause()
        }
        RoundButton { glyph: "media-skip-forward"; tip: i18n("Next"); enabled: media.active && media.player.canGoNext; onClicked: media.player.Next() }
    }
}
