import QtQuick
import qs.services

// Round icon button; squishes into a squircle when pressed.
Rectangle {
    id: b
    property int cp: 0
    property int size: 36
    property real iconSize: size * 0.5
    property bool filled: false
    property bool checked: false
    property color fg: checked ? Theme.fgPrimary : filled ? Theme.fgSecondaryContainer : Theme.fgSurfaceVariant
    property color bgColor: checked ? Theme.primary : filled ? Theme.secondaryContainer : "transparent"
    property color hoverColor: Theme.alpha(Theme.fgSurface, 0.10)
    signal clicked()
    signal rightClicked()

    implicitWidth: size
    implicitHeight: size
    radius: mouse.pressed ? size * 0.32 : size / 2
    Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
    color: (mouse.containsMouse && !checked && !filled) ? hoverColor : bgColor
    Behavior on color { ColorAnimation { duration: 160 } }

    Icon {
        anchors.centerIn: parent
        cp: b.cp
        size: b.iconSize
        color: b.fg
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: ev => ev.button === Qt.RightButton ? b.rightClicked() : b.clicked()
    }
}
