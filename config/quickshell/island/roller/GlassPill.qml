import QtQuick
import qs.services

// Frosted capsule used by the chooser for its chips and labels.
Item {
    id: gp
    default property alias content: holder.data
    property real pad: 4
    implicitWidth: holder.childrenRect.width + pad * 2
    implicitHeight: Math.max(36, holder.childrenRect.height + 8)
    width: implicitWidth
    height: implicitHeight
    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.glassPanel
        border.width: 1
        border.color: Theme.glassEdge
    }
    Item {
        id: holder
        x: gp.pad
        width: childrenRect.width
        height: childrenRect.height
        anchors.verticalCenter: parent.verticalCenter
    }
}
