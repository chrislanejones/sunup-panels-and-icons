// Night light: how warm the screen goes, and when. These are KDE's own settings,
// the same ones as in System Settings.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3
import org.kde.plasma.plasma5support as P5

ColumnLayout {
    id: page
    spacing: 8
    property int warmth: 4500       // kelvin; lower is warmer
    property string when: ""        // always, sun or times
    property string from: "18:00"
    property string until: "06:00"
    signal changed()

    readonly property string read: "echo \"warmth=$(kreadconfig6 --file kwinrc --group NightColor --key NightTemperature --default 4500)\"; "
        + "echo \"mode=$(kreadconfig6 --file kwinrc --group NightColor --key Mode --default DarkLight)\"; "
        + "echo \"source=$(kreadconfig6 --file knighttimerc --group General --key Source --default Location)\"; "
        + "echo \"from=$(kreadconfig6 --file knighttimerc --group Times --key SunsetStart --default 18:00:00)\"; "
        + "echo \"until=$(kreadconfig6 --file knighttimerc --group Times --key SunriseStart --default 06:00:00)\""
    P5.DataSource {
        id: sh
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            if (source !== page.read) return
            const v = {}
            for (const line of String(data["stdout"]).split("\n")) { const i = line.indexOf("="); if (i > 0) v[line.slice(0, i)] = line.slice(i + 1) }
            page.warmth = Number(v.warmth) || 4500
            page.when = v.mode === "Constant" ? "always" : v.source === "Times" ? "times" : "sun"
            page.from = String(v.from).slice(0, 5)
            page.until = String(v.until).slice(0, 5)
        }
    }
    Component.onCompleted: sh.connectSource(read)

    readonly property string kwin: "busctl --user call org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight "
    function write(file, group, key, value) { sh.connectSource("kwriteconfig6 --notify --file " + file + " --group " + group + " --key " + key + " " + value) }
    function choose(key) {
        when = key
        if (key === "always") write("kwinrc", "NightColor", "Mode", "Constant")
        else {
            write("kwinrc", "NightColor", "Mode", "DarkLight")
            write("knighttimerc", "General", "Source", key === "times" ? "Times" : "Location")
        }
        changed()
    }
    function time(key, text) {
        if (!/^([01]\d|2[0-3]):[0-5]\d$/.test(text)) return
        write("knighttimerc", "Times", key, text + ":00")
    }

    Heading { text: i18n("Warmth") }
    RowLayout {
        Layout.leftMargin: 10
        Layout.rightMargin: 6
        PC3.Label { text: i18n("Cool"); color: Kirigami.Theme.disabledTextColor }
        PC3.Slider {
            id: heat
            Layout.fillWidth: true
            from: 0; to: 50; stepSize: 1          // each step is 100 K warmer than 6000 K
            Accessible.name: i18n("Warmth")
            value: (6000 - page.warmth) / 100
            readonly property int kelvin: 6000 - Math.round(value) * 100
            // show it on the screen while dragging
            onMoved: sh.connectSource(page.kwin + "preview u " + kelvin)
            onPressedChanged: if (!pressed) {
                page.warmth = kelvin
                page.write("kwinrc", "NightColor", "NightTemperature", kelvin)
                sh.connectSource(page.kwin + "stopPreview")
            }
        }
        PC3.Label { text: i18n("Warm"); color: Kirigami.Theme.disabledTextColor }
    }
    PC3.Label { Layout.alignment: Qt.AlignHCenter; text: heat.kelvin + " K"; font.weight: Font.Bold; font.pointSize: Kirigami.Theme.defaultFont.pointSize * 2 }

    Heading { text: i18n("When") }
    Segments {
        what: i18n("Night light")
        options: [["always", i18n("Always")], ["sun", i18n("At sunset")], ["times", i18n("My times")]]
        chosen: page.when
        onPicked: key => page.choose(key)
    }
    RowLayout {
        visible: page.when === "times"
        Layout.leftMargin: 10
        spacing: 8
        PC3.Label { text: i18n("From") }
        PC3.TextField { Layout.fillWidth: true; Layout.preferredWidth: 1; text: page.from; placeholderText: "18:00"; Accessible.name: i18n("Night light starts at"); onEditingFinished: page.time("SunsetStart", text) }
        PC3.Label { text: i18n("to") }
        PC3.TextField { Layout.fillWidth: true; Layout.preferredWidth: 1; text: page.until; placeholderText: "06:00"; Accessible.name: i18n("Night light ends at"); onEditingFinished: page.time("SunriseStart", text) }
    }
    PC3.Label {
        Layout.fillWidth: true
        Layout.margins: 10
        wrapMode: Text.Wrap
        color: Kirigami.Theme.disabledTextColor
        text: page.when === "always" ? i18n("Warm all day, while night light is on.")
            : page.when === "sun" ? i18n("Warm from sunset to sunrise, where you are.")
            : i18n("Use 24-hour times, such as 21:30.")
    }
    Item { Layout.fillHeight: true }
}
