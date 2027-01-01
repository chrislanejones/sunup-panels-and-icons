import QtQuick
import QtQuick.Shapes
import org.kde.kirigami as Kirigami

// A donut that fills clockwise from the top, with the exact percent inside.
Item {
    id: r
    property int percent: 0
    property real thick: Math.max(2.5, width * 0.08)
    property bool showSign: false
    readonly property bool low: percent <= 15
    readonly property color tone: low ? Kirigami.Theme.negativeTextColor : "#f2b01e"
    readonly property real rad: (width - thick) / 2
    implicitWidth: 34
    implicitHeight: 34
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: Qt.alpha(Kirigami.Theme.textColor, 0.14); strokeWidth: r.thick; fillColor: "transparent"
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
        text: r.percent + (r.showSign ? "%" : "")
        color: r.low ? Kirigami.Theme.negativeTextColor : Kirigami.Theme.textColor
        font.family: Kirigami.Theme.defaultFont.family
        font.pixelSize: Math.round(r.width * (r.showSign ? 0.26 : r.percent >= 100 ? 0.34 : 0.44))
        font.weight: Font.Bold
        font.features: { "tnum": 1 }
    }
}
