import QtQuick
import Quickshell
import qs.services
import qs.components
import "../services/timefmt.js" as TF

// Hover the island while a timer or a download runs: big controls (like Peek for music).
Item {
    id: lc
    readonly property string kind: Timers.active ? "timer" : "transfer"     // same order as the island
    readonly property var t: Timers.primary
    readonly property var xfer: Transfers.primary
    implicitWidth: 380
    implicitHeight: 76

    // progress ring
    Item {
        id: ring
        x: 12
        anchors.verticalCenter: parent.verticalCenter
        width: 52; height: 52
        Ring {
            anchors.fill: parent
            value: lc.kind === "timer" ? (lc.t && lc.t.kind !== "stopwatch" ? 1 - Timers.progress(lc.t) : 1)
                 : (lc.xfer && lc.xfer.pct >= 0 ? lc.xfer.pct / 100 : -1)
            color: lc.kind === "timer" && lc.t && lc.t.kind === "pomodoro" && lc.t.phase === "break" ? Theme.green : Theme.primary
            track: Theme.islandRaised
        }
        Icon {
            anchors.centerIn: parent
            size: 20
            color: Theme.islandFg
            cp: lc.kind === "transfer" ? (lc.xfer && lc.xfer.kind === "copy" ? Theme.ic.copy : Theme.ic.download)
              : lc.t && lc.t.kind === "stopwatch" ? Theme.ic.timer
              : lc.t && lc.t.kind === "pomodoro" ? (lc.t.phase === "break" ? Theme.ic.coffee : Theme.ic.hourglass)
              : Theme.ic.timerOutline
        }
    }
    Column {
        anchors.left: ring.right; anchors.leftMargin: 12
        anchors.right: controls.left; anchors.rightMargin: 8
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        Label {
            width: parent.width
            text: lc.kind === "timer" ? (lc.t ? Timers.text(lc.t) : "") : (lc.xfer ? lc.xfer.name : "")
            color: Theme.islandFg
            size: lc.kind === "timer" ? 20 : 14
            bold: true
            font.features: ({ "tnum": 1 })
        }
        Label {
            width: parent.width
            color: Theme.islandDim
            size: 12
            text: lc.kind === "timer"
                  ? (lc.t ? (lc.t.kind === "pomodoro" ? lc.t.label + "  ·  round " + lc.t.round : lc.t.label) + (lc.t.paused ? "  ·  paused" : "")
                          + (Timers.list.length > 1 ? "  ·  +" + (Timers.list.length - 1) + " more" : "") : "")
                  : (lc.xfer ? lc.xfer.verb + (lc.xfer.pct >= 0 ? " " + lc.xfer.pct + "%" : "") + "  ·  " + lc.xfer.detail
                          + (Transfers.items.length > 1 ? "  ·  +" + (Transfers.items.length - 1) + " more" : "") : "")
        }
    }
    Row {
        id: controls
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        visible: lc.kind === "timer" && lc.t !== null
        IconButton { size: 34; cp: Theme.ic.plus; visible: lc.t && lc.t.kind === "timer"; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Timers.addMinute(lc.t.id) }
        IconButton { size: 38; cp: lc.t && lc.t.paused ? Theme.ic.play : Theme.ic.pause; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Timers.toggle(lc.t.id) }
        IconButton { size: 34; cp: Theme.ic.close; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Timers.cancel(lc.t.id) }
    }
    IconButton {
        anchors.right: parent.right; anchors.rightMargin: 10
        anchors.verticalCenter: parent.verticalCenter
        visible: lc.kind === "transfer" && Transfers.downloadsDir !== ""
        size: 36; cp: Theme.ic.folder; fg: Theme.islandFg; hoverColor: Theme.islandRaised
        onClicked: Quickshell.execDetached(["xdg-open", Transfers.downloadsDir])
    }
}
