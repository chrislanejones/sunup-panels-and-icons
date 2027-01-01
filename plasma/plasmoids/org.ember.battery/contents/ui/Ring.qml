import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// A donut that fills clockwise from the top, with the exact percent inside.
Item {
    id: r
    property int percent: 0
    property bool charging: false
    property real thick: Math.max(2.5, width * 0.09)
    property bool showSign: false
    readonly property bool low: percent <= 15 && !charging
    readonly property color tone: low ? Kirigami.Theme.negativeTextColor : "#f2b01e"
    readonly property real rad: (width - thick) / 2
    implicitWidth: 34
    implicitHeight: 34
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(Kirigami.Theme.textColor, 0.18); strokeWidth: r.thick; fillColor: "transparent"
            PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: r.rad; radiusY: r.rad; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: r.percent > 0 ? r.tone : "transparent"; strokeWidth: r.thick; fillColor: "transparent"
            capStyle: r.percent >= 100 ? ShapePath.FlatCap : ShapePath.RoundCap
            PathAngleArc { centerX: r.width / 2; centerY: r.height / 2; radiusX: r.rad; radiusY: r.rad; startAngle: -90; sweepAngle: 3.6 * Math.min(100, r.percent) }
        }
    }
    Text {
        id: num
        anchors.centerIn: parent
        anchors.verticalCenterOffset: r.charging ? -r.width * 0.09 : 0
        text: r.percent + (r.showSign ? "%" : "")
        color: r.low ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: Math.round(r.width * (r.showSign ? 0.26 : r.percent >= 100 ? 0.33 : r.charging ? 0.36 : 0.40))
        font.weight: Font.DemiBold
        font.features: { "tnum": 1 }
    }
    // a bolt under the number while charging, so the ring stays whole
    Shape {
        id: bolt
        visible: r.charging
        anchors.horizontalCenter: parent.horizontalCenter
        y: r.height * 0.61
        width: r.width * 0.15
        height: r.height * 0.22
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeWidth: -1; fillColor: r.tone
            startX: bolt.width * 0.66; startY: 0
            PathLine { x: 0; y: bolt.height * 0.58 }
            PathLine { x: bolt.width * 0.44; y: bolt.height * 0.58 }
            PathLine { x: bolt.width * 0.34; y: bolt.height }
            PathLine { x: bolt.width; y: bolt.height * 0.40 }
            PathLine { x: bolt.width * 0.56; y: bolt.height * 0.40 }
            PathLine { x: bolt.width * 0.66; y: 0 }
        }
    }
}
