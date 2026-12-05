import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Widgets
import Quickshell.Hyprland
import qs.services
import qs.components
import "layout.js" as LY

// ╭──────────────────────────────────────────────────────────────╮
// │  Overview (Super+Tab): every workspace of this monitor with   │
// │  its windows. Click a window to go there, middle-click to     │
// │  close it, drag it onto another workspace to move it.         │
// │  Only the current workspace is live; the rest are snapshots   │
// │  (keeps integrated GPUs cool: LIVE_PREVIEWS=0 → all stills).  │
// ╰──────────────────────────────────────────────────────────────╯
PanelWindow {
    id: ov
    readonly property bool open: Shell.overviewOpen
    property var targetScreen: null
    screen: targetScreen
    property bool mapped: false

    readonly property var hMon: targetScreen ? Hyprland.monitorFor(targetScreen) : null
    readonly property var mon: hMon ? { x: hMon.x, y: hMon.y, w: hMon.width / Math.max(0.1, hMon.scale), h: hMon.height / Math.max(0.1, hMon.scale) }
                                    : { x: 0, y: 0, w: 1920, h: 1080 }
    readonly property int activeWs: hMon && hMon.activeWorkspace ? hMon.activeWorkspace.id : 1

    readonly property var wsIds: {
        if (!hMon) return [1];
        const ids = Hyprland.workspaces.values.filter(w => w.monitor === hMon).map(w => w.id);
        return LY.workspaceIds(ids, activeWs);
    }
    readonly property var g: LY.grid(wsIds.length, width * 0.86, height * 0.70, mon.w / Math.max(1, mon.h), 5, 22)
    readonly property real tileW: Math.min(g.tileW, width * 0.42)
    readonly property real tileH: tileW * mon.h / Math.max(1, mon.w)

    property int sel: 0                                   // keyboard-selected workspace index
    property var dragging: null                           // HyprlandToplevel being dragged
    property int dropTarget: -1

    onOpenChanged: {
        if (open) {
            const want = Shell.focusedScreen;
            targetScreen = Quickshell.screens.find(s => s.name === want) || Quickshell.screens[0];
            Hyprland.refreshToplevels();
            Hyprland.refreshWorkspaces();
            unmap.stop();
            mapped = true;
            sel = Math.max(0, wsIds.indexOf(activeWs));
            focusTimer.restart();
        } else unmap.restart();
    }
    Timer { id: unmap; interval: 260; onTriggered: ov.mapped = false }
    Timer { id: focusTimer; interval: 30; onTriggered: keys.forceActiveFocus() }
    function close() { Shell.overviewOpen = false; }
    function go(id) { Hypr.focusWorkspace(id); close(); }

    visible: mapped
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hyprisland-overview"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    // dim + (Hyprland blurs behind it)
    Rectangle {
        anchors.fill: parent
        color: Theme.alpha(Theme.surface, 0.42)
        opacity: ov.open ? 1 : 0
        Behavior on opacity { Anim { token: "effectsDefault" } }
    }
    MouseArea { anchors.fill: parent; onClicked: ov.close() }

    Item {
        id: keys
        focus: true
        Keys.onPressed: ev => {
            const n = ov.wsIds.length, cols = ov.g.cols;
            if (ev.key === Qt.Key_Escape || (ev.key === Qt.Key_Tab && (ev.modifiers & Qt.MetaModifier))) ov.close();
            else if (ev.key === Qt.Key_Right || ev.key === Qt.Key_Tab) ov.sel = (ov.sel + 1) % n;
            else if (ev.key === Qt.Key_Left || ev.key === Qt.Key_Backtab) ov.sel = (ov.sel - 1 + n) % n;
            else if (ev.key === Qt.Key_Down) ov.sel = Math.min(n - 1, ov.sel + cols);
            else if (ev.key === Qt.Key_Up) ov.sel = Math.max(0, ov.sel - cols);
            else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter || ev.key === Qt.Key_Space) ov.go(ov.wsIds[ov.sel]);
            else if (ev.key >= Qt.Key_1 && ev.key <= Qt.Key_9) ov.go(ev.key - Qt.Key_0);
            else if (ev.text && /\S/.test(ev.text) && !(ev.modifiers & (Qt.ControlModifier | Qt.MetaModifier | Qt.AltModifier))) {
                // start typing → search
                ov.close();
                Shell.toggleLauncher(ev.text);
            } else return;
            ev.accepted = true;
        }
    }

    Grid {
        id: tiles
        anchors.centerIn: parent
        columns: ov.g.cols
        spacing: 22
        opacity: ov.open ? 1 : 0
        scale: ov.open ? 1 : 0.94
        Behavior on opacity { Anim { token: "effectsDefault" } }
        Behavior on scale { Anim { token: "spatialDefault" } }

        Repeater {
            model: ov.mapped ? ov.wsIds : []
            delegate: Item {
                id: tile
                required property int modelData
                required property int index
                readonly property int wsId: modelData
                readonly property bool isActive: wsId === ov.activeWs
                readonly property bool isSel: index === ov.sel
                readonly property bool isDrop: ov.dragging !== null && ov.dropTarget === index
                readonly property var wins: Hyprland.toplevels.values.filter(t => t.workspace && t.workspace.id === tile.wsId)
                width: ov.tileW
                height: ov.tileH + 26

                Rectangle {
                    id: frame
                    width: ov.tileW
                    height: ov.tileH
                    radius: 16
                    color: Theme.alpha(Theme.surfaceContainer, 0.55)
                    border.width: tile.isDrop ? 3 : tile.isActive || tile.isSel ? 2 : 1
                    border.color: tile.isDrop ? Theme.tertiary : tile.isActive ? Theme.primary : tile.isSel ? Theme.alpha(Theme.primary, 0.6) : Theme.glassEdge
                    clip: true
                    Behavior on border.color { CAnim { token: "effectsFast" } }

                    // wallpaper behind the windows
                    Image {
                        anchors.fill: parent
                        source: Theme.wallpaper ? "file://" + encodeURI(Theme.wallpaper) : ""
                        sourceSize.width: 480
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        opacity: 0.85
                    }
                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        onEntered: ov.sel = tile.index
                        onClicked: ov.go(tile.wsId)
                    }
                    Label {
                        visible: tile.wins.length === 0
                        anchors.centerIn: parent
                        text: Hyprland.workspaces.values.some(w => w.id === tile.wsId) ? "Empty" : "New workspace"
                        color: Theme.fgSurfaceVariant
                        size: 12
                    }

                    Repeater {
                        model: tile.wins
                        delegate: Item {
                            id: win
                            required property var modelData
                            readonly property var t: modelData
                            readonly property var ipc: win.t.lastIpcObject || {}
                            readonly property var r: win.ipc.at && win.ipc.size ? LY.windowRect(win.ipc.at, win.ipc.size, ov.mon, ov.tileW)
                                                                        : { x: ov.tileW * 0.15, y: ov.tileH * 0.15, w: ov.tileW * 0.7, h: ov.tileH * 0.7 }
                            readonly property string cls: win.ipc["class"] || (win.t.wayland ? win.t.wayland.appId : "") || ""
                            x: r.x; y: r.y; width: r.w; height: r.h
                            z: win.ipc.floating ? 2 : 1
                            property bool held: false

                            ClippingRectangle {
                                anchors.fill: parent
                                radius: 8
                                color: Theme.alpha(Theme.surfaceContainerHigh, 0.9)
                                border.width: hov.containsMouse ? 2 : 0
                                border.color: Theme.primary
                                ScreencopyView {
                                    id: shot
                                    anchors.fill: parent
                                    captureSource: ov.open && win.t.wayland ? win.t.wayland : null
                                    live: tile.isActive && Settings.livePreviews
                                    constraintSize.width: ov.tileW
                                    constraintSize.height: ov.tileH
                                    paintCursor: false
                                    Component.onCompleted: if (!live) captureFrame()
                                }
                                IconImage {
                                    anchors.centerIn: parent
                                    visible: !shot.hasContent
                                    implicitSize: Math.min(parent.width, parent.height) * 0.45
                                    source: Quickshell.iconPath((DesktopEntries.heuristicLookup(win.cls) || {}).icon || win.cls.toLowerCase(), "application-x-executable")
                                    asynchronous: true
                                }
                            }
                            MouseArea {
                                id: hov
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                cursorShape: drag.active ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                drag.target: win
                                drag.threshold: 6
                                onEntered: ov.sel = tile.index
                                onPressed: ev => { if (ev.button === Qt.LeftButton) { win.held = true; win.z = 10; } }
                                onPositionChanged: if (drag.active) { ov.dragging = win.t; ov.dropTarget = ov.tileAt(win); }
                                onReleased: ev => {
                                    const target = ov.dropTarget;
                                    const wasDrag = drag.active || ov.dragging !== null;
                                    win.held = false; win.z = win.ipc.floating ? 2 : 1;
                                    ov.dragging = null; ov.dropTarget = -1;
                                    // snap back to the bound position; the move (if any) re-lays it out
                                    win.x = Qt.binding(() => win.r.x); win.y = Qt.binding(() => win.r.y);
                                    if (wasDrag) {
                                        if (target >= 0 && ov.wsIds[target] !== tile.wsId) { Hypr.moveWindow(win.t, ov.wsIds[target]); refresh.restart(); }
                                    }
                                }
                                onClicked: ev => {
                                    if (ev.button === Qt.MiddleButton) { Hypr.closeWindow(win.t); refresh.restart(); return; }
                                    if (!drag.active) { Hypr.focusWindow(win.t); ov.close(); }
                                }
                            }
                        }
                    }
                }
                Row {
                    anchors.horizontalCenter: frame.horizontalCenter
                    anchors.top: frame.bottom; anchors.topMargin: 6
                    spacing: 6
                    Label { text: String(tile.wsId); color: tile.isActive ? Theme.primary : Theme.fgSurface; size: 13; bold: true }
                    Label { visible: tile.wins.length > 0; text: tile.wins.length + (tile.wins.length === 1 ? " window" : " windows"); color: Theme.fgSurfaceVariant; size: 12 }
                }
            }
        }
    }
    Timer { id: refresh; interval: 180; onTriggered: { Hyprland.refreshToplevels(); Hyprland.refreshWorkspaces(); } }

    // which tile is under the dragged window's center
    function tileAt(item) {
        const p = item.mapToItem(tiles, item.width / 2, item.height / 2);
        for (let i = 0; i < tiles.children.length; i++) {
            const c = tiles.children[i];
            if (c.wsId === undefined) continue;
            if (p.x >= c.x && p.x <= c.x + c.width && p.y >= c.y && p.y <= c.y + c.height) return c.index;
        }
        return -1;
    }

    // hint
    Label {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 40
        opacity: ov.open ? 0.85 : 0
        Behavior on opacity { Anim { token: "effectsSlow" } }
        text: "Click to go  ·  drag to move  ·  middle-click to close  ·  type to search"
        color: Theme.fgSurface
        size: 12.5
    }
}
