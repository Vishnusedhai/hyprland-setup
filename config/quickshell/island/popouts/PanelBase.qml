import QtQuick
import qs.services
import qs.components

// Shared look for the drop-down panels: title row + content column.
Column {
    id: p
    property string title: ""
    property bool showSwitch: false
    property bool switchOn: false
    signal switchToggled()
    default property alias content: body.data

    spacing: 10

    Item {
        width: parent.width
        height: 34
        Label {
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            text: p.title
            size: 16
            bold: true
        }
        Switch {
            visible: p.showSwitch
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            checked: p.switchOn
            onToggled: p.switchToggled()
        }
    }
    Column {
        id: body
        width: parent.width
        spacing: 4
    }
}
