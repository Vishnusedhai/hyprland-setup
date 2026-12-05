import QtQuick
import Quickshell
import qs.services
import qs.components

// Incoming phone call (KDE Connect): caller + mute / dismiss, like iOS' call pill.
Item {
    id: c
    implicitWidth: 400
    implicitHeight: 62

    Rectangle {
        id: disc
        x: 10
        anchors.verticalCenter: parent.verticalCenter
        width: 42; height: 42; radius: 21
        color: Theme.alpha(Theme.green, 0.22)
        Icon { anchors.centerIn: parent; cp: Theme.ic.call; size: 21; color: Theme.green }
        // ringing pulse
        Rectangle {
            anchors.centerIn: parent
            width: parent.width; height: parent.height; radius: width / 2
            color: "transparent"
            border.width: 2
            border.color: Theme.green
            SequentialAnimation on scale {
                running: c.visible && Phone.call !== null; loops: Animation.Infinite
                NumberAnimation { from: 1; to: 1.45; duration: 1100; easing.type: Easing.OutCubic }
            }
            SequentialAnimation on opacity {
                running: c.visible && Phone.call !== null; loops: Animation.Infinite
                NumberAnimation { from: 0.7; to: 0; duration: 1100; easing.type: Easing.OutCubic }
            }
        }
    }
    Column {
        anchors.left: disc.right; anchors.leftMargin: 12
        anchors.right: buttons.left; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 1
        Label { width: parent.width; text: Phone.caller; color: Theme.islandFg; size: 14.5; bold: true }
        Label { width: parent.width; text: "Incoming call" + (Phone.name ? "  ·  " + Phone.name : ""); color: Theme.islandDim; size: 12 }
    }
    Row {
        id: buttons
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 8
        IconButton { size: 40; cp: Theme.ic.bellOff; fg: Theme.islandFg; bgColor: Theme.islandRaised; hoverColor: Theme.islandHover; onClicked: Phone.mute() }
        IconButton { size: 40; cp: Theme.ic.close; fg: "white"; bgColor: Theme.red; hoverColor: Qt.darker(Theme.red, 1.15); onClicked: Phone.endCall() }
    }
}
