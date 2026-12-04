import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

// Full player for the expanded island.
Item {
    id: mb
    implicitHeight: 112

    Component.onCompleted: Media.tracking = true
    Component.onDestruction: Media.tracking = false

    ClippingRectangle {
        id: art
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        width: 100; height: 100; radius: 18
        color: Theme.islandRaised
        Image {
            anchors.fill: parent
            source: Media.art
            fillMode: Image.PreserveAspectCrop
            sourceSize.width: 256
            asynchronous: true
        }
        Icon { anchors.centerIn: parent; visible: Media.art === ""; cp: Theme.ic.music; size: 36; color: Theme.islandFg }
    }

    Column {
        anchors.left: art.right
        anchors.leftMargin: 16
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2

        Label { width: parent.width; text: Media.title || "Unknown"; color: Theme.islandFg; size: 16; bold: true }
        Label { width: parent.width; text: Media.artist; color: Theme.islandDim; size: 13 }

        Squiggle {
            width: parent.width
            height: 24
            playing: Media.playing
            progress: Media.progress
            activeColor: Theme.primary
            trackColor: Theme.islandHover
            onSeek: v => Media.seek(v)
        }
        Item {
            width: parent.width
            height: 36
            Label {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                text: Media.player ? Media.fmt(Media.player.position) : ""
                color: Theme.islandDim
                size: 11
            }
            Row {
                anchors.centerIn: parent
                spacing: 8
                IconButton { size: 34; cp: Theme.ic.prev; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Media.prev() }
                Rectangle {
                    width: 40; height: 40
                    radius: Media.playing ? 13 : 20
                    Behavior on radius { SpringAnimation { spring: 4; damping: 0.4 } }
                    color: Theme.primary
                    Icon { anchors.centerIn: parent; cp: Media.playing ? Theme.ic.pause : Theme.ic.play; size: 22; color: Theme.fgPrimary }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Media.toggle() }
                }
                IconButton { size: 34; cp: Theme.ic.next; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Media.next() }
            }
            Label {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                text: Media.player ? Media.fmt(Media.player.length) : ""
                color: Theme.islandDim
                size: 11
            }
        }
    }
}
