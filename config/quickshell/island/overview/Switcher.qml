import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs.services
import qs.components
import "layout.js" as LY

// ╭──────────────────────────────────────────────────────────────╮
// │  Alt+Tab with previews. Hold Alt, tap Tab to step (Shift+Tab   │
// │  back), let go of Alt to switch. Esc cancels; click works too. │
// │  Most recently used first; only the selected card is live.    │
// ╰──────────────────────────────────────────────────────────────╯
PanelWindow {
    id: sw
    property bool open: false
    property var targetScreen: null
    screen: targetScreen
    property bool mapped: false

    property var items: []            // HyprlandToplevel, MRU order
    property int sel: 0
    property var mru: []              // window addresses, newest first

    // track focus to keep our own MRU order (cheap; no hyprctl calls)
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() {
            const t = Hyprland.activeToplevel;
            if (!t || sw.open) return;
            sw.mru = LY.mruPush(sw.mru, t.address, Hyprland.toplevels.values.map(x => x.address), 64);
        }
    }

    // Hyprland binds ALT+Tab → hl.dsp.global("quickshell:altTab") (see binds.lua)
    GlobalShortcut { name: "altTab"; description: "Window switcher: next"; onPressed: sw.step(1) }
    GlobalShortcut { name: "altTabPrev"; description: "Window switcher: previous"; onPressed: sw.step(-1) }

    function step(d) {
        if (!open) { show(d); return; }
        const n = items.length;
        if (n) sel = (sel + d + n) % n;
    }
    function show(d) {
        const all = Hyprland.toplevels.values.filter(t => t.workspace && t.workspace.id > 0);
        if (all.length === 0) return;
        items = LY.mruSort(all, mru, t => t.address);
        // a quick Alt+Tab swaps to the previous window
        sel = items.length > 1 ? (d > 0 ? 1 : items.length - 1) : 0;
        const want = Shell.focusedScreen;
        targetScreen = Quickshell.screens.find(s => s.name === want) || Quickshell.screens[0];
        unmap.stop();
        mapped = true;
        open = true;
        gotKey = false;
        focusTimer.restart();
    }
    function commit() {
        if (!open) return;
        const t = items[sel];
        open = false;
        if (t) Hypr.focusWindow(t);
    }
    function cancel() { open = false; }
    onOpenChanged: if (!open) unmap.restart()
    Timer { id: unmap; interval: 200; onTriggered: { sw.mapped = false; sw.items = []; } }
    Timer { id: focusTimer; interval: 10; onTriggered: keys.forceActiveFocus() }
    property bool gotKey: false

    visible: mapped
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hyprisland-switcher"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    MouseArea { anchors.fill: parent; onClicked: sw.cancel() }

    Item {
        id: keys
        focus: true
        Keys.onPressed: ev => {
            // Alt was already up when we got the keyboard: the first key without Alt decides
            if (!sw.gotKey) { sw.gotKey = true; if (!(ev.modifiers & Qt.AltModifier) && ev.key !== Qt.Key_Alt && ev.key !== Qt.Key_Escape) { sw.commit(); ev.accepted = true; return; } }
            if (ev.key === Qt.Key_Escape) sw.cancel();
            else if (ev.key === Qt.Key_Tab || ev.key === Qt.Key_Right) sw.step(1);
            else if (ev.key === Qt.Key_Backtab || ev.key === Qt.Key_Left) sw.step(-1);
            else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) sw.commit();
            else if (ev.key === Qt.Key_Q || ev.key === Qt.Key_W) {          // Alt+Tab, then Q: close that window
                const t = sw.items[sw.sel];
                if (t) { Hypr.closeWindow(t); sw.items = sw.items.filter(x => x !== t); sw.sel = Math.min(sw.sel, sw.items.length - 1); if (!sw.items.length) sw.cancel(); }
            } else return;
            ev.accepted = true;
        }
        Keys.onReleased: ev => {
            sw.gotKey = true;
            if (ev.key === Qt.Key_Alt || ev.key === Qt.Key_Meta || ev.key === Qt.Key_AltGr) { sw.commit(); ev.accepted = true; }
        }
    }

    Rectangle {
        id: panel
        anchors.centerIn: parent
        readonly property real cardW: Math.min(260, (sw.width - 120) / Math.max(1, Math.min(sw.items.length, 6)) - 12)
        readonly property real cardH: cardW * 0.62
        width: Math.min(sw.width - 80, strip.contentWidth + 28)
        height: cardH + 74
        radius: 28
        color: Theme.glassPanel
        border.width: 1
        border.color: Theme.glassEdge
        opacity: sw.open ? 1 : 0
        scale: sw.open ? 1 : 0.96
        Behavior on opacity { Anim { token: "effectsFast" } }
        Behavior on scale { Anim { token: "spatialFast" } }

        ListView {
            id: strip
            anchors.fill: parent
            anchors.margins: 14
            orientation: ListView.Horizontal
            spacing: 12
            clip: true
            model: sw.items
            currentIndex: sw.sel
            highlightMoveDuration: Motion.duration("effectsDefault")
            boundsBehavior: Flickable.StopAtBounds
            delegate: Item {
                id: card
                required property var modelData
                required property int index
                readonly property var t: modelData
                readonly property bool cur: index === sw.sel
                readonly property var ipc: t.lastIpcObject || {}
                readonly property string cls: card.ipc["class"] || (card.t.wayland ? card.t.wayland.appId : "") || ""
                readonly property var entry: DesktopEntries.heuristicLookup(card.cls)
                width: panel.cardW
                height: strip.height

                Rectangle {
                    anchors.fill: parent
                    radius: 18
                    color: card.cur ? Theme.alpha(Theme.primary, 0.18) : cardMouse.containsMouse ? Theme.glassHover : "transparent"
                    border.width: card.cur ? 2 : 0
                    border.color: Theme.primary
                    Behavior on color { CAnim { token: "effectsFast" } }
                }
                ClippingRectangle {
                    id: thumb
                    x: 8; y: 8
                    width: parent.width - 16
                    height: panel.cardH - 8
                    radius: 12
                    color: Theme.alpha(Theme.surfaceContainerHighest, 0.6)
                    ScreencopyView {
                        id: shot
                        anchors.centerIn: parent
                        captureSource: sw.open && card.t.wayland ? card.t.wayland : null
                        live: card.cur && Settings.livePreviews
                        constraintSize.width: thumb.width
                        constraintSize.height: thumb.height
                        Component.onCompleted: if (!live) captureFrame()
                    }
                    IconImage {
                        anchors.centerIn: parent
                        visible: !shot.hasContent
                        implicitSize: 56
                        source: Quickshell.iconPath(card.entry ? card.entry.icon : card.cls.toLowerCase(), "application-x-executable")
                        asynchronous: true
                    }
                }
                Row {
                    anchors.top: thumb.bottom; anchors.topMargin: 8
                    anchors.left: parent.left; anchors.leftMargin: 12
                    anchors.right: parent.right; anchors.rightMargin: 12
                    spacing: 7
                    IconImage {
                        anchors.verticalCenter: parent.verticalCenter
                        implicitSize: 18
                        source: Quickshell.iconPath(card.entry ? card.entry.icon : card.cls.toLowerCase(), "application-x-executable")
                        asynchronous: true
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 25
                        text: card.t.title || (card.entry ? card.entry.name : card.cls)
                        size: 12.5
                        bold: card.cur
                        color: Theme.fgSurface
                    }
                }
                MouseArea {
                    id: cardMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    onEntered: sw.sel = card.index
                    onClicked: { sw.sel = card.index; sw.commit(); }
                }
            }
        }
    }
}
