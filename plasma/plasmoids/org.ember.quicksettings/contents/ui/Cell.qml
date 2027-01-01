import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// A battery that fills up. On the charger it gets a big lightning bolt.
Item {
    id: c
    property int percent: 0
    property bool plugged: false
    readonly property bool low: percent <= 15 && !plugged
    readonly property color ink: low ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
    readonly property real line: Math.max(1.5, height * 0.11)
    implicitWidth: 26
    implicitHeight: 14
    Rectangle {
        id: shell
        width: c.width - c.line * 1.6; height: c.height; radius: height * 0.28
        color: "transparent"; border.width: c.line; border.color: c.ink
        Rectangle {
            readonly property real gap: c.line * 1.9
            x: gap; y: gap; height: parent.height - gap * 2; radius: height * 0.2
            width: Math.max(1.5, (parent.width - gap * 2) * Math.min(100, c.percent) / 100)
            color: c.ink; opacity: c.plugged ? 0.45 : 1
        }
    }
    Rectangle { anchors.verticalCenter: parent.verticalCenter; x: c.width - width; width: c.line * 1.2; height: c.height * 0.42; radius: width / 2; color: c.ink }
    component Bolt: Shape {
        id: b
        property alias fill: path.fillColor
        property alias edge: path.strokeWidth
        anchors.centerIn: shell
        height: c.height * 1.45; width: height * 0.62
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            id: path
            strokeColor: fillColor; joinStyle: ShapePath.RoundJoin
            startX: b.width * 0.66; startY: 0
            PathLine { x: 0; y: b.height * 0.58 }
            PathLine { x: b.width * 0.44; y: b.height * 0.58 }
            PathLine { x: b.width * 0.34; y: b.height }
            PathLine { x: b.width; y: b.height * 0.40 }
            PathLine { x: b.width * 0.56; y: b.height * 0.40 }
            PathLine { x: b.width * 0.66; y: 0 }
        }
    }
    // the darker copy behind keeps the bolt apart from the battery
    Bolt { visible: c.plugged; fill: Kirigami.Theme.backgroundColor; edge: c.line * 2.4 }
    Bolt { visible: c.plugged; fill: "#f2b01e"; edge: 0.6 }
}
