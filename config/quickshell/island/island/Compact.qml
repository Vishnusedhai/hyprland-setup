import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

// The pill itself, split into a left and right "slot" like a phone's dynamic island.
//   idle       →        12:45   •
//   media      →  [art]              ▮▮▮
//   rec        →  ● REC             0:42
//   volume     →  🔊          ━━━━━━━━──
//   charging   →  ⚡ Charging         86%
//   workspace  →  ▣ Workspace           3
//   timer      →  ⏳ Focus             24:13
//   transfer   →  ⤓ episode-12.mp4      ◔ 45%
Item {
    id: c
    property string kind: "idle"

    readonly property bool wide: kind !== "idle"
    implicitWidth: wide ? 250 : idleRow.implicitWidth + 30
    implicitHeight: Theme.islandHeight

    SystemClock { id: clock; precision: SystemClock.Seconds }

    readonly property string recTime: {
        if (!Toggles.recording || Toggles.recStart <= 0) return "0:00";
        const s = Math.max(0, Math.floor((clock.date.getTime() - Toggles.recStart) / 1000));
        return Math.floor(s / 60) + ":" + (s % 60 < 10 ? "0" : "") + (s % 60);
    }

    // ── idle ──
    Row {
        id: idleRow
        anchors.centerIn: parent
        spacing: 7
        opacity: c.kind === "idle" ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { Anim { token: "effectsFast" } }
        Icon {
            visible: Notifs.dnd
            anchors.verticalCenter: parent.verticalCenter
            cp: Theme.ic.bellOff
            size: 13
            color: Theme.islandDim
        }
        Icon {
            visible: Toggles.game
            anchors.verticalCenter: parent.verticalCenter
            cp: Theme.ic.game
            size: 13
            color: Theme.primary
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            text: Qt.formatDateTime(clock.date, "HH:mm")
            color: Theme.islandFg
            size: 13.5
            bold: true
        }
        Rectangle {
            visible: Notifs.unread > 0 && !Notifs.dnd
            anchors.verticalCenter: parent.verticalCenter
            width: 6; height: 6; radius: 3
            color: Theme.primary
        }
    }

    // ── left slot ──
    Item {
        id: leftSlot
        x: 8
        width: 120
        height: parent.height
        opacity: c.wide ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { Anim { token: "effectsFast" } }

        // media: album art
        ClippingRectangle {
            visible: c.kind === "media"
            anchors.verticalCenter: parent.verticalCenter
            width: 20; height: 20; radius: 6
            color: Theme.islandRaised
            Image {
                anchors.fill: parent
                source: Media.art
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 48
                asynchronous: true
            }
            Icon { anchors.centerIn: parent; visible: Media.art === ""; cp: Theme.ic.music; size: 12; color: Theme.islandFg }
        }
        // recording
        Row {
            visible: c.kind === "rec"
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Rectangle {
                width: 9; height: 9; radius: 4.5
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.red
                SequentialAnimation on opacity {
                    running: c.kind === "rec"
                    loops: Animation.Infinite
                    NumberAnimation { to: 0.25; duration: 650 }
                    NumberAnimation { to: 1; duration: 650 }
                }
            }
            Label { text: "REC"; color: Theme.red; size: 12; bold: true }
        }
        // timer / stopwatch / pomodoro
        Row {
            visible: c.kind === "timer"
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                readonly property var t: Timers.primary
                color: t && t.kind === "pomodoro" && t.phase === "break" ? Theme.green : Theme.orange
                cp: !t ? Theme.ic.timerOutline : t.kind === "stopwatch" ? Theme.ic.timer : t.kind === "pomodoro" ? (t.phase === "break" ? Theme.ic.coffee : Theme.ic.hourglass) : Theme.ic.timerOutline
            }
            Label {
                width: 86
                text: Timers.primary ? Timers.primary.label : ""
                color: Theme.islandFg
                size: 12.5
                bold: true
            }
        }
        // download / copy
        Row {
            visible: c.kind === "transfer"
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                size: 15
                color: Theme.primary
                cp: Transfers.primary && Transfers.primary.kind === "copy" ? Theme.ic.copy : Theme.ic.download
            }
            Label {
                width: 92
                text: Transfers.primary ? Transfers.primary.name : ""
                color: Theme.islandFg
                size: 12.5
                bold: true
                elide: Text.ElideMiddle
            }
        }
        // volume / brightness / mic / charging / workspace: icon (+ word)
        Row {
            visible: ["volume", "brightness", "kbd", "mic", "charging", "workspace"].indexOf(c.kind) >= 0
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Icon {
                anchors.verticalCenter: parent.verticalCenter
                size: 16
                color: c.kind === "charging" ? Theme.green : (c.kind === "mic" && Shell.activityFlag) ? Theme.red : Theme.islandFg
                cp: c.kind === "volume" ? Theme.volumeIcon(Shell.activityValue, Shell.activityFlag)
                  : c.kind === "brightness" ? Theme.ic.brightness
                  : c.kind === "kbd" ? (Shell.activityFlag ? Theme.ic.kbdLightOff : Theme.ic.kbdLight)
                  : c.kind === "mic" ? (Shell.activityFlag ? Theme.ic.micOff : Theme.ic.mic)
                  : c.kind === "charging" ? (Shell.activityFlag ? Theme.ic.bolt : Theme.ic.batFull)
                  : Theme.ic.monitor
            }
            Label {
                visible: c.kind === "charging" || c.kind === "workspace" || c.kind === "mic"
                text: c.kind === "charging" ? (Shell.activityFlag ? "Charging" : "On battery")
                    : c.kind === "mic" ? (Shell.activityFlag ? "Mic off" : "Mic on")
                    : "Workspace"
                color: Theme.islandFg
                size: 12.5
                bold: true
            }
        }
    }

    // ── right slot ──
    Item {
        id: rightSlot
        anchors.right: parent.right
        anchors.rightMargin: 12
        width: 110
        height: parent.height
        opacity: c.wide ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { Anim { token: "effectsFast" } }

        EqBars {
            visible: c.kind === "media"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            playing: Media.playing
            color: Theme.primary
            maxHeight: 13
        }
        Label {
            visible: c.kind === "rec"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: c.recTime
            color: Theme.red
            size: 12.5
            bold: true
        }
        // timer: time left (or elapsed), pomodoro break in green
        Label {
            visible: c.kind === "timer"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: Timers.primary ? Timers.text(Timers.primary) : ""
            color: Timers.primary && Timers.primary.paused ? Theme.islandDim
                 : Timers.primary && Timers.primary.kind === "pomodoro" && Timers.primary.phase === "break" ? Theme.green : Theme.orange
            size: 13
            bold: true
            font.features: ({ "tnum": 1 })
        }
        // transfer: ring + percent (a spinning ring when the size is unknown)
        Row {
            visible: c.kind === "transfer"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Label {
                anchors.verticalCenter: parent.verticalCenter
                visible: Transfers.primary && Transfers.primary.pct >= 0
                text: Transfers.primary ? Transfers.primary.pct + "%" : ""
                color: Theme.islandFg
                size: 12.5
                bold: true
            }
            Ring {
                anchors.verticalCenter: parent.verticalCenter
                width: 16; height: 16
                thickness: 2.5
                value: Transfers.primary && Transfers.primary.pct >= 0 ? Transfers.primary.pct / 100 : -1
                track: Theme.islandRaised
            }
        }
        // level bar
        Rectangle {
            visible: c.kind === "volume" || c.kind === "brightness" || c.kind === "kbd"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            width: 86; height: 5; radius: 2.5
            color: Theme.islandHover
            Rectangle {
                height: parent.height
                radius: 2.5
                width: parent.width * Math.min(1, (c.kind === "volume" && Shell.activityFlag) ? 0 : Shell.activityValue)
                color: Theme.islandFg
                Behavior on width { Anim { token: "effectsFast" } }
            }
        }
        Label {
            visible: c.kind === "charging" || c.kind === "workspace"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: c.kind === "charging" ? Math.round(Shell.activityValue * 100) + "%" : Shell.activityText
            color: c.kind === "charging" ? Theme.green : Theme.islandFg
            size: 13
            bold: true
        }
    }
}
