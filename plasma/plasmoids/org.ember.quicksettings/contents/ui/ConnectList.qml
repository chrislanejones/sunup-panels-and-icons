// The phones and computers KDE Connect knows about.
import QtQuick
import org.kde.plasma.plasma5support as P5

Item {
    id: link
    property bool live: false
    property var devices: []      // [ { id, paired, reachable, name } ]
    readonly property string list: "bash '" + Qt.resolvedUrl("../code/connect.sh").toString().replace(/^file:\/\//, "").replace(/'/g, "'\\''") + "'"
    function refresh() { sh.connectSource(list) }
    function search() { sh.connectSource("kdeconnect-cli --refresh"); soon.restart() }
    // what: pair, unpair or ring
    function run(what, id) {
        if (!/^[A-Za-z0-9_-]+$/.test(id)) return
        sh.connectSource("kdeconnect-cli -d " + id + " --" + what)
        soon.restart()
    }
    P5.DataSource {
        id: sh
        engine: "executable"
        onNewData: (source, data) => {
            disconnectSource(source)
            if (source !== link.list) return
            link.devices = String(data["stdout"]).split("\n").filter(l => l !== "").map(l => l.split("\t"))
                .map(f => ({ id: f[0], paired: f[1] === "true", reachable: f[2] === "true", name: f[3] || f[0] }))
        }
    }
    Timer { id: soon; interval: 2500; onTriggered: link.refresh() }
    Timer { running: link.live; interval: 4000; repeat: true; triggeredOnStart: true; onTriggered: link.refresh() }
}
