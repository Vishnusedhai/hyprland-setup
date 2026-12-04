import QtQuick

// Little dancing equalizer for "now playing".
Row {
    id: eq
    property bool playing: false
    property color color: "white"
    property int bars: 4
    property real maxHeight: 14
    spacing: 2
    height: maxHeight

    Repeater {
        model: eq.bars
        Rectangle {
            id: bar
            required property int index
            width: 3
            radius: 1.5
            anchors.bottom: parent ? parent.bottom : undefined
            color: eq.color
            height: eq.maxHeight * 0.3
            Behavior on height { NumberAnimation { duration: 170; easing.type: Easing.OutQuad } }
            Timer {
                interval: 160 + bar.index * 41
                repeat: true
                running: eq.playing && eq.visible
                onTriggered: bar.height = eq.maxHeight * (0.25 + Math.random() * 0.75)
                onRunningChanged: if (!running) bar.height = eq.maxHeight * 0.3
            }
        }
    }
}
