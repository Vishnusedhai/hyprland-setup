import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.services
import qs.components

// Workspace indicator for one monitor (Pixel / Noctalia style):
//   empty = small faint dot · has windows = brighter dot · active = wide accent pill
Item {
    id: ws
    property string screenName: ""

    implicitHeight: Theme.barHeight - 8
    implicitWidth: row.implicitWidth + 20

    readonly property var list: Hyprland.workspaces.values
        .filter(w => w.id > 0 && (!w.monitor || ws.screenName === "" || w.monitor.name === ws.screenName))
        .sort((a, b) => a.id - b.id)

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: Theme.glassChip
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Repeater {
            model: ws.list
            delegate: Item {
                id: slot
                required property var modelData
                readonly property bool current: modelData.active
                readonly property bool occupied: modelData.toplevels.values.length > 0
                readonly property bool urgent: modelData.urgent
                width: current ? 28 : 10
                height: 18
                Behavior on width { SpringAnimation { spring: 4.5; damping: 0.42 } }

                Rectangle {
                    anchors.centerIn: parent
                    width: slot.current ? slot.width : (slot.occupied || dotMouse.containsMouse ? 9 : 7)
                    height: slot.current ? 9 : width
                    radius: height / 2
                    color: slot.urgent ? Theme.error
                         : slot.current ? Theme.primary
                         : slot.occupied ? Theme.alpha(Theme.fgSurface, dotMouse.containsMouse ? 0.95 : 0.70)
                         : Theme.alpha(Theme.fgSurface, dotMouse.containsMouse ? 0.55 : 0.28)
                    Behavior on width { SpringAnimation { spring: 4.5; damping: 0.42 } }
                    Behavior on color { ColorAnimation { duration: 180 } }
                }
                MouseArea {
                    id: dotMouse
                    anchors.fill: parent
                    anchors.margins: -3
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: slot.modelData.activate()
                }
            }
        }
    }

    WheelHandler {
        onWheel: ev => {
            const dir = ev.angleDelta.y > 0 ? "e-1" : "e+1";
            Hyprland.dispatch(Hyprland.usingLua ? 'hl.dsp.focus({ workspace = "' + dir + '" })' : "workspace " + dir);
        }
    }
}
