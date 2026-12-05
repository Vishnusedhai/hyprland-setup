import QtQuick
import qs.services

// ColorAnimation on the shared motion tokens.
ColorAnimation {
    property string token: "effectsDefault"
    duration: Motion.duration(token)
    easing.type: Easing.BezierSpline
    easing.bezierCurve: Motion.curve(token)
}
