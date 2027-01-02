// The Speaker and Microphone lines. Each shows the one in use; press it to see
// what else is plugged in. The list changes as you plug things in or out.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5
import org.kde.plasma.private.volume

ColumnLayout {
    id: card
    property string open: ""          // "", spk or mic
    signal switched()
    spacing: 0

    // "left", then "right", out of each side of the chosen speaker
    P5.DataSource { id: player; engine: "executable"; onNewData: source => disconnectSource(source) }
    function test() {
        const say = side => "paplay --channel-map=front-" + side.toLowerCase() + " /usr/share/sounds/alsa/Front_" + side + ".wav"
        player.connectSource(say("Left") + "; " + say("Right"))
    }
    // the jack's name where there is one, else the device's
    function nameOf(d) {
        if (!d) return i18n("None")
        return d.ports.length && d.activePortIndex >= 0 ? d.ports[d.activePortIndex].description : d.description
    }

    PulseObjectFilterModel { id: outputs; filterOutInactiveDevices: true; filterVirtualDevices: true; sourceModel: SinkModel {} }
    PulseObjectFilterModel { id: inputs; filterOutInactiveDevices: true; filterVirtualDevices: true; sourceModel: SourceModel {} }

    component Field: T.AbstractButton {
        id: field
        property bool opened: false
        Layout.fillWidth: true
        implicitHeight: 34
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Keys.onReturnPressed: clicked()
        background: Rectangle { radius: 10; color: Qt.alpha(Kirigami.Theme.textColor, field.down ? 0.20 : field.hovered ? 0.15 : 0.09); border.width: field.visualFocus ? 2 : 0; border.color: Kirigami.Theme.focusColor }
        contentItem: RowLayout {
            PC3.Label { Layout.leftMargin: 10; Layout.fillWidth: true; text: field.text; textFormat: Text.PlainText; elide: Text.ElideRight; font.weight: Font.DemiBold }
            Kirigami.Icon { Layout.rightMargin: 8; Layout.preferredWidth: 14; Layout.preferredHeight: 14; source: field.opened ? "arrow-up-symbolic" : "arrow-down-symbolic"; isMask: true; color: Kirigami.Theme.textColor }
        }
    }
    // what is plugged in, under the line that was pressed
    component Choices: ColumnLayout {
        id: choices
        property var devices
        property string empty
        Layout.fillWidth: true
        Layout.leftMargin: 10
        Layout.rightMargin: 6
        Layout.bottomMargin: 6
        spacing: 4
        Repeater {
            id: list
            model: choices.visible ? choices.devices : null
            ColumnLayout {
                id: device
                required property var model
                readonly property var it: model.PulseObject
                readonly property var jacks: {
                    const found = []
                    for (let i = 0; i < it.ports.length; i++)
                        if (it.ports[i].availability !== Port.Unavailable) found.push({ at: i, name: it.ports[i].description })
                    return found.length ? found : [{ at: -1, name: it.description }]
                }
                Layout.fillWidth: true
                spacing: 4
                Repeater {
                    model: device.jacks
                    ListRow {
                        required property var modelData
                        glyph: card.open === "mic" ? "audio-input-microphone-symbolic" : "ember-audio-volume-high"
                        text: modelData.name
                        note: modelData.at < 0 ? "" : device.it.description.replace(modelData.name, "").replace(/\s*\(.*\)/, "").trim()
                        on: device.it.default && (modelData.at < 0 || device.it.activePortIndex === modelData.at)
                        onClicked: {
                            if (modelData.at >= 0) device.it.activePortIndex = modelData.at
                            device.it.default = true
                            card.switched()
                        }
                    }
                }
            }
        }
        PC3.Label { visible: list.count === 0; Layout.margins: 6; text: choices.empty; color: Kirigami.Theme.disabledTextColor }
    }

    SettingRow {
        glyph: "ember-audio-volume-high"
        label: i18n("Speaker")
        Field { text: card.nameOf(PreferredDevice.sink); opened: card.open === "spk"; Accessible.name: i18n("Speaker: %1", text); onClicked: card.open = opened ? "" : "spk" }
        T.AbstractButton {
            id: tester
            implicitHeight: 34
            implicitWidth: word.implicitWidth + 24
            hoverEnabled: true
            focusPolicy: Qt.StrongFocus
            Accessible.name: i18n("Test the speakers, left then right")
            onClicked: card.test()
            Keys.onReturnPressed: clicked()
            PC3.ToolTip { text: i18n("Says left, then right"); visible: tester.hovered }
            background: Rectangle { radius: 17; color: Qt.alpha(Kirigami.Theme.textColor, tester.down ? 0.22 : tester.hovered ? 0.17 : 0.10); border.width: tester.visualFocus ? 2 : 0; border.color: Kirigami.Theme.focusColor }
            contentItem: PC3.Label { id: word; text: i18n("Test"); font.weight: Font.Bold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        }
    }
    Choices { visible: card.open === "spk"; devices: outputs; empty: i18n("Nothing to play sound on") }
    Rectangle { Layout.fillWidth: true; Layout.leftMargin: 10; Layout.rightMargin: 10; Layout.preferredHeight: 1; color: Qt.alpha(Kirigami.Theme.textColor, 0.12) }
    SettingRow {
        glyph: "audio-input-microphone-symbolic"
        label: i18n("Microphone")
        Field { text: card.nameOf(PreferredDevice.source); opened: card.open === "mic"; Accessible.name: i18n("Microphone: %1", text); onClicked: card.open = opened ? "" : "mic" }
    }
    Choices { visible: card.open === "mic"; devices: inputs; empty: i18n("No microphone plugged in") }
    // how loud the microphone is picked up
    RowLayout {
        visible: card.open === "mic" && !!PreferredDevice.source
        Layout.fillWidth: true
        Layout.leftMargin: 10
        Layout.rightMargin: 6
        Layout.bottomMargin: 6
        PC3.Label { text: i18n("Level"); color: Kirigami.Theme.disabledTextColor }
        PC3.Slider {
            id: level
            Layout.fillWidth: true
            from: 0; to: PulseAudio.NormalVolume
            Accessible.name: i18n("Microphone level")
            value: PreferredDevice.source ? PreferredDevice.source.volume : 0
            onMoved: if (PreferredDevice.source) PreferredDevice.source.volume = Math.round(value)
        }
        PC3.Label { Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight; color: Kirigami.Theme.disabledTextColor; text: Math.round(level.value / PulseAudio.NormalVolume * 100) + "%" }
    }
}
