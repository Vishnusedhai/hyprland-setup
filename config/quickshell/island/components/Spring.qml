import QtQuick
import qs.services

// SpringAnimation on the shared motion tokens, for motion that can change target mid-flight
// (island morph, sliders, drag release). Parameters are fitted to Qt's 16 ms integrator.
SpringAnimation {
    property string token: "spatialDefault"
    spring: Motion.spring(token)
    damping: Motion.damping(token)
}
