// Pick where sound plays and which microphone listens. Only what is plugged in
// is listed, and the list changes as you plug things in or out.
import QtQuick
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.private.volume
import org.kde.plasma.plasma5support as P5

Rectangle {
    id: card
    property bool mic: false          // which side of the toggle is showing
    signal switched()
    readonly property var current: mic ? PreferredDevice.source : PreferredDevice.sink
    Layout.fillWidth: true
    implicitHeight: body.implicitHeight + 8
    radius: 12
    color: Qt.alpha(Kirigami.Theme.textColor, 0.06)

    // say "left" or "right" out of that side only, on the chosen speaker
    P5.DataSource { id: player; engine: "executable"; onNewData: source => disconnectSource(source) }
    function test(side) { player.connectSource("paplay --channel-map=front-" + side + " /usr/share/sounds/alsa/Front_" + (side === "left" ? "Left" : "Right") + ".wav") }

    PulseObjectFilterModel { id: outputs; filterOutInactiveDevices: true; filterVirtualDevices: true; sourceModel: SinkModel {} }
    PulseObjectFilterModel { id: inputs; filterOutInactiveDevices: true; filterVirtualDevices: true; sourceModel: SourceModel {} }

    // a button that is amber when it is the chosen one
    component Choice: T.AbstractButton {
        id: choice
        property bool on: false
        property string note
        property bool centred: false
        implicitHeight: 36
        hoverEnabled: true
        focusPolicy: Qt.StrongFocus
        Accessible.role: Accessible.RadioButton
        Accessible.name: note ? text + ", " + note : text
        Accessible.checked: on
        Keys.onReturnPressed: clicked()
        background: Rectangle {
            radius: 10
            color: choice.on ? Kirigami.Theme.highlightColor : Qt.alpha(Kirigami.Theme.textColor, choice.down ? 0.18 : choice.hovered ? 0.11 : 0)
            border.width: choice.visualFocus ? 2 : 0
            border.color: Kirigami.Theme.textColor
        }
        contentItem: RowLayout {
            spacing: 10
            PC3.Label { Layout.leftMargin: 10; Layout.rightMargin: choice.note ? 0 : 10; Layout.fillWidth: !choice.note; text: choice.text; textFormat: Text.PlainText; elide: Text.ElideRight; horizontalAlignment: choice.centred ? Text.AlignHCenter : Text.AlignLeft; font.weight: Font.DemiBold; color: choice.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
            PC3.Label { visible: choice.note !== ""; Layout.fillWidth: true; Layout.rightMargin: 10; text: choice.note; textFormat: Text.PlainText; elide: Text.ElideRight; horizontalAlignment: Text.AlignRight; font.pointSize: Kirigami.Theme.smallFont.pointSize; opacity: 0.7; color: choice.on ? Kirigami.Theme.highlightedTextColor : Kirigami.Theme.textColor }
        }
    }

    ColumnLayout {
        id: body
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 4 }
        spacing: 2
        RowLayout {
            Layout.fillWidth: true
            spacing: 3
            Choice { Layout.fillWidth: true; Layout.preferredWidth: 1; centred: true; text: i18n("Speakers"); on: !card.mic; onClicked: card.mic = false }
            Choice { Layout.fillWidth: true; Layout.preferredWidth: 1; centred: true; text: i18n("Microphone"); on: card.mic; onClicked: card.mic = true }
        }
        Rectangle { Layout.fillWidth: true; Layout.margins: 4; Layout.preferredHeight: 1; color: Qt.alpha(Kirigami.Theme.textColor, 0.12) }
        Repeater {
            id: list
            model: card.mic ? inputs : outputs
            ColumnLayout {
                id: device
                required property var model
                readonly property var it: model.PulseObject
                // one row for each jack with something in it; a device with none listed gets one row
                readonly property var jacks: {
                    const found = []
                    for (let i = 0; i < it.ports.length; i++)
                        if (it.ports[i].availability !== Port.Unavailable) found.push({ at: i, name: it.ports[i].description })
                    return found.length ? found : [{ at: -1, name: it.description }]
                }
                Layout.fillWidth: true
                spacing: 2
                Repeater {
                    model: device.jacks
                    Choice {
                        required property var modelData
                        Layout.fillWidth: true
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
        PC3.Label { visible: list.count === 0; Layout.fillWidth: true; Layout.margins: 8; text: card.mic ? i18n("No microphone plugged in") : i18n("Nothing to play sound on"); color: Kirigami.Theme.disabledTextColor }
        RowLayout {
            visible: !card.mic && list.count > 0
            Layout.fillWidth: true
            spacing: 3
            PC3.Label { Layout.leftMargin: 10; Layout.fillWidth: true; Layout.preferredWidth: 1; text: i18n("Test"); color: Kirigami.Theme.disabledTextColor }
            Choice { Layout.preferredWidth: 96; centred: true; text: i18n("Left"); Accessible.role: Accessible.Button; Accessible.name: i18n("Test the left speaker"); onClicked: card.test("left") }
            Choice { Layout.preferredWidth: 96; centred: true; text: i18n("Right"); Accessible.role: Accessible.Button; Accessible.name: i18n("Test the right speaker"); onClicked: card.test("right") }
        }
        // how loud the microphone is picked up
        RowLayout {
            visible: card.mic && !!card.current && list.count > 0
            Layout.fillWidth: true
            Layout.rightMargin: 10
            spacing: 8
            RoundButton { glyph: card.current && card.current.muted ? "microphone-sensitivity-muted-symbolic" : "audio-input-microphone-symbolic"; tip: card.current && card.current.muted ? i18n("Unmute microphone") : i18n("Mute microphone"); on: !!card.current && card.current.muted; onClicked: card.current.muted = !card.current.muted }
            PC3.Slider {
                id: level
                Layout.fillWidth: true
                from: 0; to: PulseAudio.NormalVolume
                Accessible.name: i18n("Microphone level")
                value: card.current ? card.current.volume : 0
                onMoved: if (card.current) card.current.volume = Math.round(value)
                background: Rectangle {
                    x: level.leftPadding
                    y: level.topPadding + (level.availableHeight - height) / 2
                    width: level.availableWidth; height: 6; radius: 3
                    color: Qt.alpha(Kirigami.Theme.textColor, 0.18)
                    Rectangle { x: level.mirrored ? parent.width - width : 0; width: level.position * parent.width; height: parent.height; radius: 3; color: Kirigami.Theme.highlightColor }
                }
                handle: Rectangle {
                    x: level.leftPadding + level.visualPosition * (level.availableWidth - width)
                    y: level.topPadding + (level.availableHeight - height) / 2
                    implicitWidth: 18; implicitHeight: 18; radius: 9
                    color: "white"
                    border.width: level.visualFocus ? 3 : 1
                    border.color: level.visualFocus ? Kirigami.Theme.highlightColor : Qt.rgba(0, 0, 0, 0.35)
                }
            }
            PC3.Label { Layout.preferredWidth: 42; horizontalAlignment: Text.AlignRight; color: Kirigami.Theme.disabledTextColor; text: Math.round(level.value / PulseAudio.NormalVolume * 100) + "%" }
        }
    }
}
