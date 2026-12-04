import QtQuick
import qs.services

// Wavy progress bar: the played part wiggles while music plays.
Canvas {
    id: c
    property real progress: 0
    property bool playing: false
    property color activeColor: "white"
    property color trackColor: "#555555"
    property real phase: 0
    property real amp: playing ? 3 : 0
    signal seek(real v)

    implicitHeight: 24
    Behavior on amp { NumberAnimation { duration: 400 } }
    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 1100; loops: Animation.Infinite; running: c.playing && c.visible }

    onProgressChanged: requestPaint()
    onPhaseChanged: requestPaint()
    onAmpChanged: requestPaint()
    onWidthChanged: requestPaint()
    onActiveColorChanged: requestPaint()
    onTrackColorChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const w = width, mid = height / 2;
        const px = Math.max(4, Math.min(w - 4, w * Math.max(0, Math.min(1, progress))));
        ctx.lineCap = "round";
        ctx.lineWidth = 3.5;
        ctx.strokeStyle = Theme.css(activeColor);
        ctx.beginPath();
        for (let x = 2; x <= px - 5; x += 1.5) {
            const y = mid + amp * Math.sin((x / 24) * Math.PI * 2 - phase);
            if (x === 2) ctx.moveTo(x, y); else ctx.lineTo(x, y);
        }
        ctx.stroke();
        if (px + 7 < w - 2) {
            ctx.strokeStyle = Theme.css(trackColor);
            ctx.beginPath();
            ctx.moveTo(px + 7, mid);
            ctx.lineTo(w - 2, mid);
            ctx.stroke();
        }
        ctx.fillStyle = Theme.css(activeColor);
        ctx.beginPath();
        ctx.roundedRect(px - 2, mid - 8, 4, 16, 2, 2);
        ctx.fill();
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: ev => c.seek(Math.max(0, Math.min(1, ev.x / c.width)))
    }
}
