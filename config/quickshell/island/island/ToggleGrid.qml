import QtQuick
import qs.services
import qs.components

// Round quick toggles with labels (Control Center style).
Grid {
    id: g
    columns: 4
    rowSpacing: 12
    columnSpacing: 0

    readonly property var items: [
        { id: "wifi", label: "Wi-Fi", cp: Net.wifiEnabled ? Theme.ic.wifi : Theme.ic.wifiOff, on: Net.wifiEnabled },
        { id: "bt", label: "Bluetooth", cp: Bt.enabled ? Theme.ic.bt : Theme.ic.btOff, on: Bt.enabled },
        { id: "dnd", label: "Focus", cp: Theme.ic.bellOff, on: Notifs.dnd },
        { id: "night", label: "Night Light", cp: Theme.ic.night, on: Toggles.night },
        { id: "caffeine", label: "Caffeine", cp: Theme.ic.coffee, on: Toggles.caffeine },
        { id: "game", label: "Game mode", cp: Theme.ic.game, on: Toggles.game },
        { id: "dark", label: "Dark theme", cp: Theme.ic.dark, on: Toggles.dark },
        { id: "record", label: "Record", cp: Theme.ic.record, on: Toggles.recording }
    ]

    function activate(id) {
        if (id === "wifi") Net.setWifi(!Net.wifiEnabled);
        else if (id === "bt") Bt.setEnabled(!Bt.enabled);
        else if (id === "dnd") Notifs.dnd = !Notifs.dnd;
        else Toggles.toggle(id);
    }

    Repeater {
        model: g.items
        delegate: Item {
            id: cell
            required property var modelData
            width: g.width / 4
            height: 74
            Rectangle {
                id: circle
                anchors.horizontalCenter: parent.horizontalCenter
                width: 50; height: 50
                radius: mouse.pressed ? 16 : 25
                Behavior on radius { SpringAnimation { spring: 6; damping: 0.45 } }
                color: cell.modelData.on ? (cell.modelData.id === "record" ? Theme.red : Theme.primary) : Theme.islandRaised
                Behavior on color { ColorAnimation { duration: 180 } }
                Icon {
                    anchors.centerIn: parent
                    cp: cell.modelData.cp
                    size: 22
                    color: cell.modelData.on ? (cell.modelData.id === "record" ? "#ffffff" : Theme.fgPrimary) : Theme.islandFg
                }
                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: g.activate(cell.modelData.id)
                }
            }
            Label {
                anchors.top: circle.bottom
                anchors.topMargin: 6
                anchors.horizontalCenter: parent.horizontalCenter
                text: cell.modelData.label
                color: Theme.islandDim
                size: 11
            }
        }
    }
}
