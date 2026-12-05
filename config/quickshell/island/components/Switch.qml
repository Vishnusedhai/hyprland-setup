import QtQuick
import qs.services

// Material 3 switch.
Rectangle {
    id: sw
    property bool checked: false
    signal toggled()

    implicitWidth: 48
    implicitHeight: 28
    radius: 14
    color: checked ? Theme.primary : Theme.surfaceContainerHighest
    border.width: checked ? 0 : 2
    border.color: Theme.outline
    Behavior on color { CAnim { token: "effectsFast" } }

    Rectangle {
        width: sw.checked ? 20 : 14
        height: width
        radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: sw.checked ? sw.width - width - 4 : 7
        color: sw.checked ? Theme.fgPrimary : Theme.outline
        Behavior on x { Spring { token: "spatialFast" } }
        Behavior on width { Anim { token: "effectsFast" } }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled()
    }
}
