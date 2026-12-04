import QtQuick
import qs.services
import qs.components

// Month calendar; arrows change month.
Column {
    id: cal
    property int offset: 0
    spacing: 6

    readonly property date today: new Date()
    readonly property var shown: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property var cells: {
        const first = new Date(shown.getFullYear(), shown.getMonth(), 1);
        const start = (first.getDay() + 6) % 7;              // Monday first
        const days = new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate();
        const out = [];
        for (let i = 0; i < start; i++) out.push(0);
        for (let d = 1; d <= days; d++) out.push(d);
        while (out.length % 7 !== 0) out.push(0);
        return out;
    }

    Item {
        width: parent.width
        height: 28
        Label {
            anchors.left: parent.left
            anchors.leftMargin: 4
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDate(cal.shown, "MMMM yyyy")
            color: Theme.islandFg
            size: 14
            bold: true
        }
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            IconButton { size: 26; cp: Theme.ic.chevronUp; rotation: -90; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: cal.offset-- }
            IconButton { size: 26; cp: Theme.ic.chevronUp; rotation: 90; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: cal.offset++ }
        }
    }
    Grid {
        columns: 7
        width: parent.width
        Repeater {
            model: ["M", "T", "W", "T", "F", "S", "S"]
            delegate: Label {
                required property var modelData
                width: cal.width / 7
                height: 20
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: Theme.islandDim
                size: 11
            }
        }
        Repeater {
            model: cal.cells
            delegate: Item {
                required property var modelData
                width: cal.width / 7
                height: 26
                readonly property bool isToday: modelData === cal.today.getDate() && cal.offset === 0
                Rectangle {
                    anchors.centerIn: parent
                    width: 24; height: 24; radius: 12
                    visible: parent.isToday
                    color: Theme.primary
                }
                Label {
                    anchors.centerIn: parent
                    visible: modelData > 0
                    text: modelData
                    color: parent.isToday ? Theme.fgPrimary : Theme.islandFg
                    size: 12
                    bold: parent.isToday
                }
            }
        }
    }
}
