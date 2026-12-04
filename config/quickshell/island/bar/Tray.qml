import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.services

// System tray icons. Left click = open app, right click = its menu.
Row {
    id: tray
    property var barWindow
    spacing: 2

    Repeater {
        model: SystemTray.items.values
        delegate: MouseArea {
            id: item
            required property var modelData
            width: Theme.barHeight - 8
            height: Theme.barHeight - 8
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor

            Rectangle {
                anchors.fill: parent
                radius: height / 2
                color: item.containsMouse ? Theme.glassHover : "transparent"
            }
            IconImage {
                anchors.centerIn: parent
                implicitSize: 16
                source: item.modelData.icon
                asynchronous: true
            }
            onClicked: ev => {
                const d = item.modelData;
                if (ev.button === Qt.LeftButton && !d.onlyMenu) d.activate();
                else if (ev.button === Qt.MiddleButton) d.secondaryActivate();
                else if (d.hasMenu && tray.barWindow) {
                    const p = item.mapToItem(null, 0, item.height);
                    d.display(tray.barWindow, p.x, p.y + 8);
                }
            }
            onWheel: ev => item.modelData.scroll(ev.angleDelta.y, false)
        }
    }
}
