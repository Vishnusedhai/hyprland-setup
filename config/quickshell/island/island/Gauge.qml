import QtQuick
import qs.services
import qs.components

// Ring gauge for the System page.
Item {
    id: g
    property real value: 0
    property int cp: 0
    property string label: ""
    property string detail: ""
    property color color: Theme.primary

    implicitWidth: 110
    implicitHeight: 128

    Canvas {
        id: ring
        width: 84; height: 84
        anchors.horizontalCenter: parent.horizontalCenter
        property real shown: g.value
        Behavior on shown { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }
        onShownChanged: requestPaint()
        property color track: Theme.islandRaised
        property color fill: g.color
        onTrackChanged: requestPaint()
        onFillChanged: requestPaint()
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const r = width / 2 - 6;
            ctx.lineWidth = 8;
            ctx.lineCap = "round";
            ctx.strokeStyle = Theme.css(ring.track);
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, r, Math.PI * 0.75, Math.PI * 2.25);
            ctx.stroke();
            ctx.strokeStyle = Theme.css(ring.fill);
            ctx.beginPath();
            ctx.arc(width / 2, height / 2, r, Math.PI * 0.75, Math.PI * 0.75 + Math.PI * 1.5 * Math.max(0.001, Math.min(1, shown)));
            ctx.stroke();
        }
        Column {
            anchors.centerIn: parent
            Icon { anchors.horizontalCenter: parent.horizontalCenter; cp: g.cp; size: 16; color: Theme.islandDim }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: g.detail; color: Theme.islandFg; size: 14; bold: true }
        }
    }
    Label {
        anchors.top: ring.bottom
        anchors.topMargin: 6
        anchors.horizontalCenter: parent.horizontalCenter
        text: g.label
        color: Theme.islandDim
        size: 11.5
    }
}
