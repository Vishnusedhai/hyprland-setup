import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// ╭──────────────────────────────────────────────────────────╮
// │  The dynamic island (one per monitor).                    │
// │  idle → live activity → peek/banner → expanded dashboard  │
// ╰──────────────────────────────────────────────────────────╯
PanelWindow {
    id: win
    required property var modelData
    screen: modelData
    readonly property string screenName: modelData ? modelData.name : ""
    readonly property bool focused: Shell.focusedScreen === "" || Shell.focusedScreen === screenName

    anchors.top: true
    margins.top: Theme.islandTop
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hyprisland"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    color: "transparent"

    implicitWidth: 620
    implicitHeight: Math.max(300, (modelData ? modelData.height : 1080) - Theme.islandTop - 10)
    mask: Region { item: island }

    property bool hovered: false
    property bool peek: false

    // What the pill should be showing right now (highest priority first)
    readonly property string mode: {
        if (Shell.expanded && Shell.expandedScreen === screenName) return "expanded";
        if (Phone.call !== null && focused) return "call";
        if (Notifs.current !== null && focused) return "banner";
        if (Shell.toastData !== null && focused) return "toast";
        if (Shell.activity !== "" && focused) return "activity";
        if (peek && live !== "") return "live";
        if (peek && Media.has) return "peek";
        if (Toggles.recording) return "rec";
        if (live !== "") return live;
        if (Media.playing) return "media";
        return "idle";
    }
    // long-running live activities: a timer, then a download / copy
    readonly property string live: Timers.active ? "timer" : Transfers.active ? "transfer" : ""
    readonly property bool compactMode: ["idle", "rec", "media", "activity", "timer", "transfer"].indexOf(mode) >= 0
    readonly property string compactKind: mode === "activity" ? Shell.activity : mode === "idle" ? "idle" : compactMode ? mode : "idle"

    readonly property real targetW: mode === "expanded" ? expanded.implicitWidth
                                  : mode === "banner" ? 420
                                  : mode === "toast" ? toast.implicitWidth
                                  : mode === "peek" ? peekView.implicitWidth
                                  : mode === "live" ? liveCard.implicitWidth
                                  : mode === "call" ? callView.implicitWidth
                                  : compact.implicitWidth
    readonly property real targetH: mode === "expanded" ? Math.min(expanded.implicitHeight, win.implicitHeight - 6)
                                  : mode === "banner" ? banner.implicitHeight + 16
                                  : mode === "peek" ? peekView.implicitHeight
                                  : mode === "live" ? liveCard.implicitHeight
                                  : mode === "call" ? callView.implicitHeight
                                  : mode === "toast" ? toast.implicitHeight
                                  : Theme.islandHeight

    onModeChanged: Notifs.paused = (mode === "banner" && hovered)

    Item {
        id: island
        anchors.horizontalCenter: parent.horizontalCenter
        width: win.targetW
        height: win.targetH

        // Springy morph between shapes
        Behavior on width  { Spring { token: "spatialDefault"; epsilon: 0.25 } }
        Behavior on height { Spring { token: "spatialDefault"; epsilon: 0.25 } }

        property real r: win.mode === "expanded" ? 34 : (win.mode === "banner" || win.mode === "peek" || win.mode === "live") ? 28 : height / 2
        Behavior on r { Spring { token: "spatialDefault" } }

        Rectangle {
            anchors.fill: parent
            radius: island.r
            // Frosted, theme-tinted glass (Hyprland blurs behind it); a bit denser when expanded so text stays easy to read
            color: win.mode === "expanded" ? Theme.islandBgExpanded : Theme.islandBg
            border.width: 1
            border.color: Theme.glassEdge
            Behavior on color { CAnim { token: "effectsSlow" } }
            layer.enabled: ["expanded", "banner", "peek", "toast", "live", "call"].indexOf(win.mode) >= 0
            layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#50000000"; shadowBlur: 1.0; shadowVerticalOffset: 6 }
        }

        Item {
            anchors.fill: parent
            clip: true

            Compact {
                id: compact
                anchors.centerIn: parent
                width: implicitWidth
                kind: win.compactKind
                opacity: win.compactMode ? 1 : 0
                visible: opacity > 0.01
                scale: opacity > 0.5 ? 1 : 0.9
                Behavior on opacity { Anim { token: "effectsFast" } }
                Behavior on scale { Spring { token: "spatialDefault" } }
            }

            Toast {
                id: toast
                anchors.centerIn: parent
                width: implicitWidth
                opacity: win.mode === "toast" ? 1 : 0
                visible: opacity > 0.01
                scale: opacity > 0.5 ? 1 : 0.92
                Behavior on opacity { Anim { token: "effectsFast" } }
                Behavior on scale { Spring { token: "spatialDefault" } }
            }

            Peek {
                id: peekView
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                opacity: win.mode === "peek" ? 1 : 0
                visible: opacity > 0.01
                enabled: win.mode === "peek"
                Behavior on opacity { Anim { token: "effectsDefault" } }
            }

            // v2 pieces load on their own: if one ever fails, the rest of the island and the bar keep working
            Loader {
                id: liveCard
                source: "LiveCard.qml"
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                opacity: win.mode === "live" ? 1 : 0
                visible: opacity > 0.01
                enabled: win.mode === "live"
                Behavior on opacity { Anim { token: "effectsDefault" } }
            }

            Loader {
                id: callView
                source: "Call.qml"
                anchors.centerIn: parent
                opacity: win.mode === "call" ? 1 : 0
                visible: opacity > 0.01
                enabled: win.mode === "call"
                scale: opacity > 0.5 ? 1 : 0.92
                Behavior on opacity { Anim { token: "effectsFast" } }
                Behavior on scale { Spring { token: "spatialFast" } }
            }

            NotifCard {
                id: banner
                x: 8
                y: 8
                width: 420 - 16
                n: Notifs.current
                dark: true
                opacity: win.mode === "banner" ? 1 : 0
                visible: opacity > 0.01
                enabled: win.mode === "banner"
                Behavior on opacity { Anim { token: "effectsDefault" } }
                onActivated: Notifs.next()
            }

            Expanded {
                id: expanded
                anchors.horizontalCenter: parent.horizontalCenter
                y: 0
                width: implicitWidth
                maxHeight: win.implicitHeight - 6
                opacity: win.mode === "expanded" ? 1 : 0
                visible: opacity > 0.01
                enabled: win.mode === "expanded"
                Behavior on opacity { Anim { token: "effectsDefault" } }
            }
        }

        // Click the pill to open the dashboard; middle = play/pause; scroll = volume
        MouseArea {
            anchors.fill: parent
            enabled: ["expanded", "banner", "peek", "live", "call"].indexOf(win.mode) < 0
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: ev => {
                if (win.mode === "toast") { Shell.toastData = null; return; }
                if (ev.button === Qt.MiddleButton) Media.toggle();
                else if (ev.button === Qt.RightButton) Shell.expand("notifications", win.screenName);
                else Shell.expand("home", win.screenName);
            }
            onWheel: ev => Audio.setVolume(Audio.volume + (ev.angleDelta.y > 0 ? 0.03 : -0.03))
        }
        // Peek: click opens the full dashboard
        MouseArea {
            anchors.fill: parent
            enabled: win.mode === "peek" || win.mode === "live"
            z: -1
            onClicked: Shell.expand("home", win.screenName)
        }

        HoverHandler {
            id: hover
            onHoveredChanged: {
                win.hovered = hovered;
                if (hovered) { leaveTimer.stop(); if (Media.has || win.live !== "") peekTimer.restart(); }
                else { peekTimer.stop(); leaveTimer.restart(); }
                Notifs.paused = (win.mode === "banner" && hovered);
            }
        }
    }

    Timer { id: peekTimer; interval: 450; onTriggered: if (win.hovered && ["media", "idle", "rec", "timer", "transfer"].indexOf(win.mode) >= 0) win.peek = true }
    Timer { id: leaveTimer; interval: 500; onTriggered: if (!win.hovered) win.peek = false }
}
