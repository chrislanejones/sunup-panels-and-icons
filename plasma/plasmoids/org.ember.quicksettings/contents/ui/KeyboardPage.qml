// Every keyboard layout that is set up; the one in use is amber.
import QtQuick
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.plasma.components as PC3

ColumnLayout {
    id: page
    spacing: 6
    Layouts { id: keys; live: page.visible }
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentHeight: rows.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: rows
            width: parent.width
            spacing: 6
            Repeater {
                model: keys.list
                DeviceCard {
                    required property int index
                    required property var modelData
                    glyph: "input-keyboard-symbolic"
                    title: keys.flag(modelData.code) + "  " + modelData.name
                    end: modelData.code.toUpperCase()
                    current: keys.current === index
                    onPressed: keys.use(index)
                }
            }
        }
    }
}
