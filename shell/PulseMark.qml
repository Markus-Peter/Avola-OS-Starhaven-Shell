// PULSE's mark: a heartbeat in a ring.
import QtQuick
import QtQuick.Shapes

Item {
    id: mark
    property color colour: Theme.accent
    Shape {
        width: 54
        height: 54
        anchors.centerIn: parent
        scale: Math.min(mark.width, mark.height) / 54
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: mark.colour
            strokeWidth: 1.8
            fillColor: Qt.alpha(mark.colour, 0.14)
            PathAngleArc { centerX: 27; centerY: 27; radiusX: 24; radiusY: 24; startAngle: 0; sweepAngle: 360 }
        }
        ShapePath {
            strokeColor: mark.colour
            strokeWidth: 2.8
            fillColor: "transparent"
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg { path: "M9 28H18L22 20L27 38L32 14L36 28H45" }
        }
    }
}
