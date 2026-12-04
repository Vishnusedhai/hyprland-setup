import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

// Hover the island while music plays: a quick mini-player.
Item {
    id: p
    implicitWidth: 380
    implicitHeight: 76

    ClippingRectangle {
        id: art
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 52; height: 52; radius: 12
        color: Theme.islandRaised
        Image {
            anchors.fill: parent
            source: Media.art
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 128
            asynchronous: true
        }
        Icon { anchors.centerIn: parent; visible: Media.art === ""; cp: Theme.ic.music; size: 22; color: Theme.islandFg }
    }
    Column {
        anchors.left: art.right
        anchors.leftMargin: 12
        anchors.right: controls.left
        anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Label { width: parent.width; text: Media.title || "Nothing playing"; color: Theme.islandFg; size: 14; bold: true }
        Label { width: parent.width; text: Media.artist; color: Theme.islandDim; size: 12.5; visible: text !== "" }
    }
    Row {
        id: controls
        anchors.right: parent.right
        anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        IconButton { size: 34; cp: Theme.ic.prev; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Media.prev() }
        IconButton { size: 38; cp: Media.playing ? Theme.ic.pause : Theme.ic.play; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Media.toggle() }
        IconButton { size: 34; cp: Theme.ic.next; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Media.next() }
    }
}
