import QtQuick
import QtQuick.Shapes
import qs.services

// Circular progress. value 0..1, or -1 for "busy" (a spinning arc).
Item {
    id: r
    property real value: 0
    property color color: Theme.primary
    property color track: Theme.alpha(Theme.fgSurface, 0.12)
    property real thickness: 4
    readonly property bool busy: value < 0
    property real shown: busy ? 0.28 : Math.max(0, Math.min(1, value))
    Behavior on shown { enabled: !r.busy; Anim { token: "effectsDefault" } }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        rotation: r.busy ? spin.angle : 0
        ShapePath {
            fillColor: "transparent"
            strokeColor: r.track
            strokeWidth: r.thickness
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: r.width / 2; centerY: r.height / 2
                radiusX: (r.width - r.thickness) / 2; radiusY: radiusX
                startAngle: 0; sweepAngle: 360
            }
        }
        ShapePath {
            fillColor: "transparent"
            strokeColor: r.color
            strokeWidth: r.thickness
            capStyle: ShapePath.RoundCap
            PathAngleArc {
                centerX: r.width / 2; centerY: r.height / 2
                radiusX: (r.width - r.thickness) / 2; radiusY: radiusX
                startAngle: -90; sweepAngle: 360 * r.shown
            }
        }
    }
    Item {
        id: spin
        visible: false
        property real angle: 0
        NumberAnimation on angle { running: r.busy && r.visible; from: 0; to: 360; duration: 1100; loops: Animation.Infinite }
    }
}
