// Flag and code of the keyboard layout in use. Shown only when there is more
// than one: press to swap between two, or to pick from a longer list.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Item {
    id: chip
    property bool live: false
    readonly property bool many: keys.list.length > 1
    readonly property var now: keys.list[keys.current] || ({ code: "", name: "" })
    signal openList()
    implicitHeight: 34
    Layouts { id: keys; live: chip.live }
    Pill {
        anchors { left: parent.left; verticalCenter: parent.verticalCenter }
        text: keys.flag(chip.now.code) + "  " + chip.now.code.toUpperCase()
        Accessible.name: i18n("Keyboard layout: %1", chip.now.name)
        onClicked: if (keys.list.length === 2) keys.use(1 - keys.current); else chip.openList()
    }
}
