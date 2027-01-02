// The speakers or microphones that are plugged in: the one in use, then the
// others. The list changes as you plug things in or out.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.private.volume

ColumnLayout {
    id: page
    property bool mic: false
    property string open: ""
    readonly property string glyph: mic ? "audio-input-microphone-symbolic" : "ember-audio-volume-high"
    signal changed()
    spacing: 6

    // "left", then "right", out of each side of the chosen speaker
    P5.DataSource { id: player; engine: "executable"; onNewData: source => disconnectSource(source) }
    function test() {
        const say = side => "paplay --channel-map=front-" + side.toLowerCase() + " /usr/share/sounds/alsa/Front_" + side + ".wav"
        player.connectSource(say("Left") + "; " + say("Right"))
    }

    PulseObjectFilterModel { id: devices; filterOutInactiveDevices: true; filterVirtualDevices: true; sourceModel: page.mic ? inputs : outputs }
    SinkModel { id: outputs }
    SourceModel { id: inputs }

    // one card for each jack with something in it; a device with none listed gets one
    component Jacks: ColumnLayout {
        id: device
        required property var model
        property bool inUse
        readonly property var it: model.PulseObject
        readonly property var jacks: {
            const found = []
            for (let i = 0; i < it.ports.length; i++)
                if (it.ports[i].availability !== Port.Unavailable) found.push({ at: i, name: it.ports[i].description })
            return found.length ? found : [{ at: -1, name: it.description }]
        }
        Layout.fillWidth: true
        spacing: 6
        Repeater {
            model: device.jacks
            DeviceCard {
                id: card
                required property var modelData
                readonly property bool using: device.it.default && (modelData.at < 0 || device.it.activePortIndex === modelData.at)
                readonly property string key: device.it.index + ":" + modelData.at
                visible: using === device.inUse
                glyph: page.glyph
                title: modelData.name
                note: modelData.at < 0 ? "" : device.it.description.replace(modelData.name, "").replace(/\s*\(.*\)/, "").trim()
                current: using
                opened: page.open === key
                onPressed: page.open = opened ? "" : key

                RowLayout {
                    visible: card.using
                    PC3.Label { text: page.mic ? i18n("Level") : i18n("Volume"); font.weight: Font.DemiBold }
                    PC3.Slider {
                        id: level
                        Layout.fillWidth: true
                        from: 0; to: PulseAudio.NormalVolume
                        Accessible.name: page.mic ? i18n("Microphone level") : i18n("Volume")
                        value: device.it.volume
                        onMoved: { device.it.volume = Math.round(value); page.changed() }
                    }
                    PC3.Label { Layout.preferredWidth: 40; horizontalAlignment: Text.AlignRight; text: Math.round(level.value / PulseAudio.NormalVolume * 100) + "%" }
                }
                RowLayout {
                    spacing: 8
                    Pill {
                        visible: !card.using
                        Layout.fillWidth: true
                        main: true
                        text: i18n("Use this")
                        onClicked: {
                            if (card.modelData.at >= 0) device.it.activePortIndex = card.modelData.at
                            device.it.default = true
                            page.open = ""
                            page.changed()
                        }
                    }
                    Pill {
                        visible: card.using
                        Layout.fillWidth: true
                        text: device.it.muted ? i18n("Unmute") : i18n("Mute")
                        onClicked: { device.it.muted = !device.it.muted; page.changed() }
                    }
                    Pill {
                        visible: card.using && !page.mic
                        Layout.fillWidth: true
                        text: i18n("Test left and right")
                        onClicked: page.test()
                    }
                }
            }
        }
    }

    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.preferredHeight: lists.implicitHeight
        contentHeight: lists.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: lists
            width: parent.width
            spacing: 6
            Heading { text: i18n("In use") }
            Repeater { model: devices; delegate: Jacks { inUse: true } }
            Heading { text: i18n("Also plugged in") }
            Repeater { id: others; model: devices; delegate: Jacks { inUse: false } }
            PC3.Label { Layout.fillWidth: true; Layout.margins: 10; wrapMode: Text.Wrap; color: Kirigami.Theme.disabledTextColor; text: page.mic ? i18n("Plug in another microphone and it will show here.") : i18n("Plug in headphones or a speaker and they will show here.") }
        }
    }
}
