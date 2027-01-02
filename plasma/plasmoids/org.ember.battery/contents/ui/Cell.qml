// A battery standing up, plus at the top, that fills to show the charge. On the
// charger it has a lightning bolt inside: dark where the charge has reached it,
// light where it is still empty. Drawn on a 22 x 22 grid.
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

Item {
    id: c
    property int percent: 0
    property bool plugged: false
    readonly property bool low: percent <= 15 && !plugged
    readonly property color ink: low ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
    implicitWidth: 22
    implicitHeight: 22

    component Bolt: Shape {
        property alias color: path.fillColor
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            id: path
            strokeColor: "transparent"; strokeWidth: 0
            startX: 12.6; startY: 5.4
            PathLine { x: 7.2; y: 12.6 }
            PathLine { x: 10.5; y: 12.6 }
            PathLine { x: 9.4; y: 18.6 }
            PathLine { x: 14.8; y: 11 }
            PathLine { x: 11.4; y: 11 }
            PathLine { x: 12.6; y: 5.4 }
        }
    }

    Item {
        width: 22; height: 22
        anchors.centerIn: parent
        scale: Math.min(c.width, c.height) / 22

        Rectangle { x: 8; y: 0.2; width: 6; height: 3; radius: 1; color: c.ink }                                  // plus end
        Rectangle { x: 3.5; y: 2.2; width: 15; height: 19.8; radius: 3.5; color: "transparent"; border.width: 1.7; border.color: c.ink }
        Bolt { visible: c.plugged; color: c.ink }                                                                 // over the empty part
        // the charge, rising from the bottom, with its own dark copy of the bolt
        Item {
            id: charge
            readonly property real most: 15
            x: 6; width: 10
            height: Math.max(1, most * Math.min(100, c.percent) / 100)
            y: 19.6 - height
            clip: true
            Rectangle { y: charge.height - charge.most; width: parent.width; height: charge.most; radius: 1.5; color: c.ink }
            Bolt { visible: c.plugged; x: -charge.x; y: -charge.y; color: Kirigami.Theme.backgroundColor }
        }
        // plus and minus, where there is room to read them
        Text { visible: c.width >= 60; x: -2; y: 1.5; text: "+"; color: c.ink; font.pixelSize: 5; font.weight: Font.Bold; renderType: Text.QtRendering }
        Text { visible: c.width >= 60; x: -2; y: 15.5; text: "−"; color: c.ink; font.pixelSize: 5; font.weight: Font.Bold; renderType: Text.QtRendering }
    }
}
