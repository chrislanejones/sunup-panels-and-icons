// A day and night map of the world, with the time here in the middle. Drag the
// slider to see another time. AM/PM or 24 hours follows your system's setting.
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Templates as T
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

ColumnLayout {
    id: world
    property bool live: false              // only ticks while someone can see it
    readonly property var loc: Qt.locale()
    readonly property bool halfDay: /a/i.test(loc.timeFormat(Locale.ShortFormat))
    readonly property bool dark: Kirigami.Theme.backgroundColor.hslLightness < 0.5
    property date now: new Date()
    property real played: 0                // minutes added by the play button
    property bool playing: false
    readonly property int offset: Math.round(slider.value + played)
    readonly property date shown: new Date(now.getTime() + offset * 60000)
    readonly property string stamp: Math.floor(shown.getTime() / 60000)   // the map moves by the minute
    onStampChanged: night.requestPaint()
    onDarkChanged: night.requestPaint()
    function reset() { slider.value = 0; played = 0; playing = false; now = new Date() }
    onLiveChanged: if (live) now = new Date(); else playing = false
    spacing: 8

    Timer { running: world.live; interval: 1000; repeat: true; triggeredOnStart: true; onTriggered: world.now = new Date() }
    Timer { running: world.live && world.playing; interval: 50; repeat: true; onTriggered: world.played = (world.played + 0.6) % 1440 }

    function pad(n) { return String(n).padStart(2, "0") }
    function hour(h) { return halfDay ? (h % 12 || 12) + " " + (h < 12 ? loc.amText : loc.pmText) : pad(h) }

    // where the sun is straight overhead (NOAA's short formula)
    function sun(date) {
        const rad = Math.PI / 180, d = date.getTime() / 864e5 - 10957.5
        const L = (280.460 + 0.9856474 * d) % 360, g = ((357.528 + 0.9856003 * d) % 360) * rad
        const lam = (L + 1.915 * Math.sin(g) + 0.020 * Math.sin(2 * g)) * rad
        const eps = (23.439 - 4e-7 * d) * rad
        const lat = Math.asin(Math.sin(eps) * Math.sin(lam)) / rad
        const ra = (Math.atan2(Math.cos(eps) * Math.sin(lam), Math.cos(lam)) / rad + 360) % 360
        const eq = ((L - ra + 540) % 360 - 180) * 4
        const utc = date.getUTCHours() + date.getUTCMinutes() / 60 + date.getUTCSeconds() / 3600
        return { lat: lat, lng: wrap(-(utc - 12) * 15 - eq / 4) }
    }
    function wrap(deg) { return ((deg + 540) % 360 + 360) % 360 - 180 }

    Item {
        id: map
        Layout.fillWidth: true
        Layout.preferredHeight: Math.round(width / 2)
        readonly property var over: world.sun(world.shown)
        Accessible.role: Accessible.Graphic
        Accessible.name: i18n("World map showing where it is day and night")

        Item {
            id: picture
            anchors.fill: parent
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: corners; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
            Rectangle { anchors.fill: parent; color: world.dark ? "#2c303a" : "#dce6ea" }
            // lines every 30 degrees
            Repeater { model: 11; Rectangle { required property int index; x: (index + 1) * map.width / 12; width: 1; height: map.height; color: Qt.alpha(Kirigami.Theme.textColor, 0.07) } }
            Repeater { model: 5; Rectangle { required property int index; y: (index + 1) * map.height / 6; height: 1; width: map.width; color: Qt.alpha(Kirigami.Theme.textColor, 0.07) } }
            Image { anchors.fill: parent; source: "land.svg"; sourceSize.width: width * 2; sourceSize.height: height * 2; smooth: true; mipmap: true }
            Canvas {
                id: night
                anchors.fill: parent
                onWidthChanged: requestPaint()
                onPaint: {
                    const c = getContext("2d"), over = world.sun(world.shown), rad = Math.PI / 180
                    const decl = Math.abs(over.lat) < 0.1 ? (over.lat < 0 ? -0.1 : 0.1) : over.lat
                    const south = decl > 0 ? 1 : -1     // which pole is dark
                    c.clearRect(0, 0, width, height)
                    c.fillStyle = world.dark ? "rgba(6, 8, 14, 0.24)" : "rgba(22, 40, 66, 0.16)"
                    // three layers, each a little further into the night, for a soft edge
                    for (const dusk of [0, 4, 8]) {
                        c.beginPath()
                        c.moveTo(0, south > 0 ? height + 20 : -20)
                        for (let lng = -180; lng <= 180; lng += 2) {
                            const lat = Math.atan(-Math.cos((lng - over.lng) * rad) / Math.tan(decl * rad)) / rad - south * dusk
                            c.lineTo((lng + 180) / 360 * width, (90 - lat) / 180 * height)
                        }
                        c.lineTo(width, south > 0 ? height + 20 : -20)
                        c.closePath()
                        c.fill()
                    }
                }
            }
            // the sun
            Item {
                x: (map.over.lng + 180) / 360 * map.width
                y: (90 - map.over.lat) / 180 * map.height
                Rectangle { anchors.centerIn: parent; width: 40; height: 40; radius: 20; color: Qt.alpha(Kirigami.Theme.highlightColor, 0.25) }
                Rectangle { anchors.centerIn: parent; width: 16; height: 16; radius: 8; color: Kirigami.Theme.highlightColor; border.width: 2; border.color: "white" }
            }
            // what hour it is across the world
            Rectangle {
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 24
                color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.75)
                Repeater {
                    model: 12
                    PC3.Label {
                        required property int index
                        readonly property int h: index * 2
                        readonly property real utc: world.shown.getUTCHours() + world.shown.getUTCMinutes() / 60
                        x: (world.wrap((h - utc) * 15) + 180) / 360 * parent.width - width / 2
                        anchors.verticalCenter: parent.verticalCenter
                        text: world.hour(h)
                        font.pointSize: Kirigami.Theme.smallFont.pointSize
                        font.weight: h === 12 ? Font.Bold : Font.Normal
                        font.features: { "tnum": 1 }
                        color: h === 12 ? (world.dark ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor) : Qt.alpha(Kirigami.Theme.textColor, h === 0 ? 0.5 : 0.8)
                    }
                }
            }
        }
        Rectangle { id: corners; anchors.fill: parent; radius: 12; visible: false; layer.enabled: true }

        // the time here
        Rectangle {
            anchors.centerIn: parent
            width: words.implicitWidth + 40
            height: words.implicitHeight + 20
            radius: 16
            color: Qt.alpha(Kirigami.Theme.backgroundColor, 0.86)
            ColumnLayout {
                id: words
                anchors.centerIn: parent
                spacing: 2
                Row {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 6
                    readonly property int h: world.shown.getHours()
                    PC3.Label { id: big; text: (world.halfDay ? (parent.h % 12 || 12) : world.pad(parent.h)) + ":" + world.pad(world.shown.getMinutes()); font.pointSize: Kirigami.Theme.defaultFont.pointSize * 3; font.weight: Font.Bold; font.features: { "tnum": 1 } }
                    PC3.Label { anchors.baseline: big.baseline; text: ":" + world.pad(world.shown.getSeconds()); color: world.dark ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.7; font.weight: Font.Bold; font.features: { "tnum": 1 } }
                    PC3.Label { anchors.baseline: big.baseline; visible: world.halfDay; text: parent.h < 12 ? world.loc.amText : world.loc.pmText; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 1.7; font.weight: Font.Bold }
                }
                PC3.Label { Layout.alignment: Qt.AlignHCenter; text: world.shown.toLocaleDateString(world.loc, Locale.LongFormat); font.weight: Font.DemiBold }
                PC3.Label { Layout.alignment: Qt.AlignHCenter; text: "UTC " + world.hour24(); color: Kirigami.Theme.disabledTextColor; font.features: { "tnum": 1 } }
                PC3.Label {
                    Layout.alignment: Qt.AlignHCenter
                    visible: world.offset !== 0
                    text: (world.offset > 0 ? "+" : "−") + Math.floor(Math.abs(world.offset) / 60) + "h " + world.pad(Math.abs(world.offset) % 60) + "m " + i18n("from now")
                    font.weight: Font.DemiBold
                    color: world.dark ? Kirigami.Theme.highlightColor : Kirigami.Theme.textColor
                }
            }
        }
    }
    function hour24() {
        const h = shown.getUTCHours(), m = pad(shown.getUTCMinutes())
        return halfDay ? (h % 12 || 12) + ":" + m + " " + (h < 12 ? loc.amText : loc.pmText) : pad(h) + ":" + m
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        RoundButton { round: true; glyph: world.playing ? "media-playback-pause-symbolic" : "media-playback-start-symbolic"; tip: world.playing ? i18n("Pause") : i18n("Play the day"); onClicked: world.playing = !world.playing }
        PC3.Slider {
            id: slider
            Layout.fillWidth: true
            from: -720; to: 720; stepSize: 5; value: 0
            Accessible.name: i18n("Minutes from now")
            background: Rectangle {
                x: slider.leftPadding
                y: slider.topPadding + (slider.availableHeight - height) / 2
                width: slider.availableWidth; height: 6; radius: 3
                color: Qt.alpha(Kirigami.Theme.textColor, 0.18)
                // from now (the middle) to where the knob is
                Rectangle { x: Math.min(0.5, slider.visualPosition) * parent.width; width: Math.abs(slider.visualPosition - 0.5) * parent.width; height: parent.height; color: Kirigami.Theme.highlightColor }
            }
            handle: Rectangle {
                x: slider.leftPadding + slider.visualPosition * (slider.availableWidth - width)
                y: slider.topPadding + (slider.availableHeight - height) / 2
                implicitWidth: 18; implicitHeight: 18; radius: 9
                color: "white"
                border.width: slider.visualFocus ? 3 : 1
                border.color: slider.visualFocus ? Kirigami.Theme.highlightColor : Qt.rgba(0, 0, 0, 0.35)
            }
        }
        T.AbstractButton {
            id: back
            implicitHeight: 30
            implicitWidth: word.implicitWidth + 28
            hoverEnabled: true
            Accessible.name: word.text
            onClicked: world.reset()
            Keys.onReturnPressed: clicked()
            background: Rectangle { radius: 15; color: Qt.alpha(Kirigami.Theme.textColor, back.down ? 0.20 : back.hovered ? 0.15 : 0.08); border.width: back.visualFocus ? 2 : 0; border.color: Kirigami.Theme.focusColor }
            contentItem: PC3.Label { id: word; text: i18n("Now"); font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
        }
    }
}
