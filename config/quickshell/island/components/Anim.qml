import QtQuick
import qs.services

// NumberAnimation that follows the shared motion tokens (services/Motion.qml).
//   Behavior on opacity { Anim {} }                       effectsDefault
//   Behavior on x { Anim { token: "spatialDefault" } }    moves with a slight overshoot
NumberAnimation {
    property string token: "effectsDefault"
    duration: Motion.duration(token)
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Motion.curve(token)
}
