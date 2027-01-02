// The keyboard layouts set up in System Settings, and which one is on.
import QtQuick
import org.kde.plasma.plasma5support as P5

Item {
    id: layouts
    property bool live: false     // only looks while someone can see it
    property var list: []         // [ { code, name } ]
    property int current: 0
    readonly property string bus: "busctl --user --json=short call org.kde.keyboard /Layouts org.kde.KeyboardLayouts "

    // a flag from the two-letter code, where the code is a country
    function flag(code) {
        const c = String(code).toUpperCase()
        return /^[A-Z]{2}$/.test(c) ? String.fromCodePoint(0x1F1E6 + c.charCodeAt(0) - 65, 0x1F1E6 + c.charCodeAt(1) - 65) : "⌨"
    }
    function refresh() { sh.connectSource(bus + "getLayoutsList"); sh.connectSource(bus + "getLayout") }
    function use(i) { current = i; sh.connectSource(bus + "setLayout u " + Number(i)) }

    P5.DataSource {
        id: sh
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            let reply = null
            try { reply = JSON.parse(data["stdout"]).data[0] } catch (e) { return }
            if (source.endsWith("getLayoutsList")) layouts.list = reply.map(l => ({ code: l[0], name: l[2] }))
            else if (source.endsWith("getLayout")) layouts.current = reply
        }
    }
    Timer { running: layouts.live; interval: 1500; repeat: true; triggeredOnStart: true; onTriggered: layouts.refresh() }
}
