import QtQuick
import qs.services
import qs.components

// A pill button (icon + text) for the chooser.
Rectangle {
    id: chip
    property int cp: 0
    property string text: ""
    property bool checked: false
    signal clicked()
    height: 28
    width: chipRow.implicitWidth + 24
    radius: 14
    color: checked ? Theme.primary : chipMouse.containsMouse ? Theme.glassHover : "transparent"
    Behavior on color { ColorAnimation { duration: 150 } }
    Row {
        id: chipRow
        anchors.centerIn: parent
        spacing: 6
        Icon { anchors.verticalCenter: parent.verticalCenter; visible: chip.cp !== 0; cp: chip.cp; size: 14; color: chip.checked ? Theme.fgPrimary : Theme.fgSurface }
        Label { anchors.verticalCenter: parent.verticalCenter; text: chip.text; size: 12; bold: true; color: chip.checked ? Theme.fgPrimary : Theme.fgSurface }
    }
    MouseArea { id: chipMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: chip.clicked() }
}
