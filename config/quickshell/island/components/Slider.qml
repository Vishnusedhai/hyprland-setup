import QtQuick
import qs.services

// Thick slider with an icon inside (click the icon to mute). Emits moved(0..1).
Item {
    id: s
    property real value: 0.5
    property int cp: 0
    property bool muted: false
    property bool dark: false            // style for the black island
    signal moved(real v)
    signal iconClicked()

    implicitHeight: 44
    property real live: 0
    readonly property real shown: drag.pressed ? live : value
    readonly property real fillW: Math.max(height, Math.min(1, shown) * width)
    readonly property color trackColor: dark ? Theme.islandRaised : Theme.secondaryContainer
    readonly property color fillColor: muted ? Theme.outline : Theme.primary
    readonly property color iconColor: Theme.fgPrimary

    Rectangle { anchors.fill: parent; radius: height / 2; color: s.trackColor }
    Rectangle {
        height: parent.height
        width: s.fillW
        radius: height / 2
        color: s.fillColor
        Behavior on width { enabled: !drag.pressed; SpringAnimation { spring: 5; damping: 0.5 } }
    }
    Icon {
        x: 13
        anchors.verticalCenter: parent.verticalCenter
        cp: s.cp
        size: 19
        color: s.iconColor
        MouseArea { anchors.fill: parent; anchors.margins: -8; cursorShape: Qt.PointingHandCursor; onClicked: s.iconClicked() }
    }
    MouseArea {
        id: drag
        anchors.fill: parent
        anchors.leftMargin: 44
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function at(mx) { return Math.max(0, Math.min(1, (mx + 44) / s.width)); }
        onPressed: ev => { s.live = at(ev.x); s.moved(s.live); }
        onPositionChanged: ev => { if (pressed) { s.live = at(ev.x); s.moved(s.live); } }
        onWheel: ev => s.moved(Math.max(0, Math.min(1, s.value + (ev.angleDelta.y > 0 ? 0.05 : -0.05))))
    }
}
