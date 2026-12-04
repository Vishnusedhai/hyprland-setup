import QtQuick
import qs.services

// A list row for the bar panels (Wi-Fi network, Bluetooth device, output ...).
Rectangle {
    id: r
    property int cp: 0
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property bool busy: false
    property int trailing: 0               // optional trailing icon
    signal clicked()

    implicitHeight: subtitle !== "" ? 52 : 44
    radius: 14
    color: active ? Theme.primaryContainer : mouse.containsMouse ? Theme.surfaceContainerHighest : "transparent"
    Behavior on color { ColorAnimation { duration: 140 } }

    Icon {
        id: lead
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        cp: r.cp
        size: 20
        color: r.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
    }
    Column {
        anchors.left: lead.right
        anchors.leftMargin: 12
        anchors.right: tail.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        Label {
            width: parent.width
            text: r.title
            color: r.active ? Theme.fgPrimaryContainer : Theme.fgSurface
            size: 13.5
            bold: r.active
        }
        Label {
            width: parent.width
            visible: r.subtitle !== ""
            text: r.subtitle
            color: r.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
            size: 11.5
        }
    }
    Item {
        id: tail
        anchors.right: parent.right
        anchors.rightMargin: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 20
        height: 20
        Icon {
            anchors.centerIn: parent
            visible: !r.busy && r.trailing > 0
            cp: r.trailing
            size: 18
            color: r.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
        }
        Rectangle {
            visible: r.busy
            anchors.centerIn: parent
            width: 16; height: 16; radius: 8
            color: "transparent"
            border.width: 2
            border.color: Theme.primary
            RotationAnimation on rotation { running: r.busy; from: 0; to: 360; duration: 900; loops: Animation.Infinite }
            Rectangle { width: 6; height: 6; color: Theme.surfaceContainer; anchors.top: parent.top; anchors.right: parent.right }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: r.clicked()
    }
}
