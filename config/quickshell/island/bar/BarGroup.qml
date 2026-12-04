import QtQuick
import qs.services

// A soft capsule that groups a few bar items together.
Item {
    id: g
    default property alias content: row.data
    property real spacing: 0
    property real padding: 3
    implicitHeight: Theme.barHeight - 8
    implicitWidth: row.implicitWidth + padding * 2

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.glassChip
    }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: g.spacing
    }
}
