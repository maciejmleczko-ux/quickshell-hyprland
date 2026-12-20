import QtQuick
import QtQuick.Shapes
import "../../common"

// Circular gauge: a faint full track and a rounded arc for `value` (0..1), clockwise from
// the top (or a 270° speedometer arc with `gauge: true`). The arc springs to new values.
Item {
    id: root

    property real value: 0
    property real thickness: 10
    property color color: Theme.accent
    property color trackColor: Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.08)
    property bool gauge: true

    readonly property real sweep: root.gauge ? 270 : 360
    readonly property real start: root.gauge ? 135 : -90
    property real shown: Math.max(0, Math.min(1, root.value))
    Behavior on shown { enabled: !Theme.reduceMotion; PanelSpring { epsilon: 0.002 } }

    readonly property real r: Math.min(width, height) / 2 - root.thickness / 2

    Shape {
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.trackColor
            strokeWidth: root.thickness
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.r; radiusY: root.r
                startAngle: root.start
                sweepAngle: root.sweep
            }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.shown > 0.002 ? root.color : "transparent"
            strokeWidth: root.thickness
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: root.width / 2; centerY: root.height / 2
                radiusX: root.r; radiusY: root.r
                startAngle: root.start
                sweepAngle: Math.max(0.5, root.sweep * root.shown)
            }
        }
    }
}
