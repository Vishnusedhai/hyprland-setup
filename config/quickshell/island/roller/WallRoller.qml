import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.services
import qs.components

// ╭──────────────────────────────────────────────────────────────╮
// │  Sliding chooser (Super+W wallpapers · Super+Ctrl+W themes).  │
// │  A row of slanted slices floating over the blurred desktop;   │
// │  the selected one opens up into a big preview and the rest    │
// │  slide past it.                                               │
// │  Keys: ←→ / wheel browse · Enter apply · Space apply & stay   │
// │        Tab wallpapers ⇄ themes · R random · A this theme/all  │
// │        S screen · Esc close                                   │
// ╰──────────────────────────────────────────────────────────────╯
PanelWindow {
    id: chooser
    required property var modelData
    screen: modelData
    readonly property bool focused: Shell.focusedScreen === "" || (modelData && Shell.focusedScreen === modelData.name)
    readonly property bool open: Shell.rollerOpen && focused
    readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts/"

    // ── state ──
    readonly property string mode: Shell.rollerMode           // walls | themes | fonts
    property var themes: []
    property var walls: []
    property var fontData: ({ current: {}, fonts: [] })        // from fonts.sh list
    property string fontSlot: "ui"                             // ui | mono | lock
    property int fi: 0                                         // selected font
    property string busyText: ""                               // "Downloading Manrope…"
    readonly property var fonts: {
        const kinds = { ui: ["sans"], mono: ["mono"], lock: ["sans", "display", "mono"] }[fontSlot];
        const all = fontData.fonts || [];
        const out = [];
        for (const k of kinds) for (const f of all) if (f.kind === k) out.push(f);
        return out;
    }
    readonly property string currentFont: (fontData.current || {})[fontSlot] || ""
    property bool loading: false
    property int wi: 0                                         // selected wallpaper
    property int ti: 0                                         // selected theme
    property bool showAll: false                               // all wallpapers vs this theme's
    property string output: ""                                 // "" = every screen
    readonly property var screenNames: Quickshell.screens.map(s => s.name)

    readonly property var items: mode === "themes" ? themes : mode === "fonts" ? fonts : walls
    readonly property int count: items.length
    readonly property int sel: mode === "themes" ? ti : mode === "fonts" ? fi : wi

    // ── geometry (scales from the 768p side monitor to 1440p) ──
    readonly property real cardW: Math.round(Math.min(width * 0.46, 860, (height - 250) / 0.6))
    readonly property real cardH: Math.round(cardW * 0.6)
    readonly property real sliceW: Math.round(cardW * 0.14)
    readonly property real sliceH: Math.round(cardH * 0.9)
    readonly property real gap: -Math.round(sliceW * 0.25)       // slices overlap a little
    readonly property real skew: Math.round(cardH * 0.06)        // slant of every edge
    readonly property real step: sliceW + gap
    readonly property int reach: Math.max(2, Math.min(14, Math.ceil((width - cardW) / 2 / step) + 1))

    // position of item i relative to the selection; wraps around like a carousel
    function relOf(i) {
        const n = count;
        if (n <= 2 * reach + 1) return i - sel;
        let d = ((i - sel) % n + n) % n;
        if (d > n / 2) d -= n;
        return d;
    }
    function fileUrl(p) {
        if (!p) return "";
        if (p.startsWith("file://")) return p;
        return "file://" + encodeURI(p).replace(/#/g, "%23").replace(/\?/g, "%3F");
    }

    function select(i) {
        if (count === 0) return;
        const n = count;
        const v = ((i % n) + n) % n;
        if (mode === "themes") ti = v; else if (mode === "fonts") fi = v; else wi = v;
    }
    function move(d) { select(sel + d); }

    function apply(keepOpen) {
        if (count === 0) return;
        if (mode === "fonts") {
            const f = fonts[fi];
            if (!f || fontSetProc.running) return;
            busyText = f.installed ? "Applying " + f.name + "…" : "Downloading " + f.name + "…";
            fontSetProc.command = [scripts + "fonts.sh", "set", fontSlot, f.id];
            fontSetProc.running = true;
            if (!keepOpen && f.installed) close();
            return;
        }
        if (mode === "themes") {
            const t = themes[ti];
            if (!t) return;
            Quickshell.execDetached([scripts + "theme.sh", "set", t.id]);
        } else {
            const w = walls[wi];
            if (!w) return;
            const args = [scripts + "wallpaper.sh", "set", w.path];
            if (output !== "") args.push(output);
            Quickshell.execDetached(args);
        }
        if (keepOpen) refreshLater.restart();
        else close();
    }
    function randomPick() {
        if (count < 2) return;
        let i = sel;
        while (i === sel) i = Math.floor(Math.random() * count);
        select(i);
    }
    function switchMode(d) {
        const order = ["walls", "themes", "fonts"];
        Shell.rollerMode = order[(order.indexOf(mode) + (d || 1) + order.length) % order.length];
    }
    function setSlot(slot) { fontSlot = slot; pickCurrentFont(); }
    function pickCurrentFont() {
        const list = fonts;
        fi = 0;
        for (let i = 0; i < list.length; i++) if (list[i].family === currentFont) { fi = i; break; }
    }
    function refreshFonts() { if (!fontsProc.running) fontsProc.running = true; }
    // Use the selected wallpaper on the lock screen
    function setLockWallpaper() {
        const w = walls[wi];
        if (mode !== "walls" || !w) return;
        Quickshell.execDetached([scripts + "lock.sh", "wallpaper", w.path]);
    }

    function close() { Shell.rollerOpen = false; }
    function refreshThemes() { if (!themesProc.running) themesProc.running = true; }
    function refreshWalls() {
        loading = true;
        const which = showAll || Theme.themeId === "auto" ? "all" : Theme.themeId;
        wallsProc.command = [scripts + "wall-list.sh", which];
        wallsProc.running = true;
    }
    Timer { id: refreshLater; interval: 1500; onTriggered: { chooser.refreshThemes(); chooser.refreshWalls(); } }

    // ── open / close ──
    property bool mapped: false
    property bool pickCurrentWall: true     // on open, start at what is in use
    property bool pickCurrentTheme: true
    property bool pickFontOnLoad: true
    onOpenChanged: {
        if (open) {
            unmap.stop();
            mapped = true;
            showAll = false;
            pickCurrentWall = true;
            pickCurrentTheme = true;
            refreshThemes();
            refreshWalls();
            pickFontOnLoad = true;
            refreshFonts();
            focusTimer.restart();
        } else unmap.restart();
    }
    onModeChanged: { focusTimer.restart(); fullTimer.restart(); }
    onSelChanged: fullTimer.restart()
    Timer { id: unmap; interval: 320; onTriggered: chooser.mapped = false }
    Timer { id: focusTimer; interval: 60; onTriggered: keys.forceActiveFocus() }

    // The big preview loads the full-size image once you stop on it for a moment
    property int fullIndex: -1
    Timer { id: fullTimer; interval: 140; onTriggered: chooser.fullIndex = chooser.sel }

    visible: mapped
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hyprisland-style"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    Process {
        id: themesProc
        // listing every wallpaper once also makes the thumbnails the theme cards use
        command: ["bash", "-c", "\"$1\"wall-list.sh all >/dev/null 2>&1; \"$1\"theme.sh list", "_", chooser.scripts]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const list = JSON.parse(this.text);
                    chooser.themes = list;
                    if (chooser.pickCurrentTheme || chooser.ti >= list.length) {
                        chooser.pickCurrentTheme = false;
                        chooser.ti = 0;
                        for (let i = 0; i < list.length; i++) if (list[i].active) { chooser.ti = i; break; }
                    }
                } catch (e) {}
            }
        }
    }
    Process {
        id: fontsProc
        command: [chooser.scripts + "fonts.sh", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(this.text);
                    const prev = chooser.fonts[chooser.fi];
                    chooser.fontData = d;
                    if (chooser.pickFontOnLoad) { chooser.pickFontOnLoad = false; chooser.pickCurrentFont(); }
                    else if (prev) {           // keep the selection on the same font after a refresh
                        const list = chooser.fonts;
                        for (let i = 0; i < list.length; i++) if (list[i].id === prev.id) { chooser.fi = i; break; }
                    }
                } catch (e) {}
            }
        }
    }
    Process {
        id: fontSetProc
        onExited: { chooser.busyText = ""; chooser.refreshFonts(); }
    }
    Process {
        id: wallsProc
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                let cur = 0;
                const lines = this.text.split("\n");
                for (let i = 0; i < lines.length; i++) {
                    const p = lines[i].split("\t");
                    if (p.length < 2 || p[0] === "") continue;
                    if (p[0] === Theme.wallpaper) cur = out.length;
                    out.push({ path: p[0], thumb: p[1], name: p[0].split("/").pop().replace(/\.[^.]+$/, "").replace(/[-_]+/g, " ") });
                }
                const sameList = out.length === chooser.walls.length && out.length > 0 && out[0].path === chooser.walls[0].path;
                chooser.walls = out;
                chooser.loading = false;
                if (!sameList || chooser.pickCurrentWall) chooser.wi = Math.min(cur, Math.max(0, out.length - 1));
                chooser.pickCurrentWall = false;
                chooser.fullIndex = chooser.sel;
            }
        }
    }

    // ── backdrop: a light dim; Hyprland blurs the desktop behind it ──
    Rectangle {
        anchors.fill: parent
        color: "#000000"
        opacity: chooser.open ? 0.32 : 0
        Behavior on opacity { NumberAnimation { duration: 240 } }
        MouseArea { anchors.fill: parent; onClicked: chooser.close() }
    }

    // ── keyboard ──
    Item {
        id: keys
        focus: true
        Keys.onPressed: ev => {
            const k = ev.key;
            if (k === Qt.Key_Escape) chooser.close();
            else if (k === Qt.Key_Left || k === Qt.Key_H || k === Qt.Key_Up || k === Qt.Key_K) chooser.move(-1);
            else if (k === Qt.Key_Right || k === Qt.Key_L || k === Qt.Key_Down || k === Qt.Key_J) chooser.move(1);
            else if (k === Qt.Key_PageUp) chooser.move(-5);
            else if (k === Qt.Key_PageDown) chooser.move(5);
            else if (k === Qt.Key_Home) chooser.select(0);
            else if (k === Qt.Key_End) chooser.select(chooser.count - 1);
            else if (k === Qt.Key_Return || k === Qt.Key_Enter) chooser.apply(false);
            else if (k === Qt.Key_Space) chooser.apply(true);
            else if (k === Qt.Key_Tab || k === Qt.Key_T) chooser.switchMode(1);
            else if (k === Qt.Key_Backtab) chooser.switchMode(-1);
            else if (chooser.mode === "fonts" && k === Qt.Key_1) chooser.setSlot("ui");
            else if (chooser.mode === "fonts" && k === Qt.Key_2) chooser.setSlot("mono");
            else if (chooser.mode === "fonts" && k === Qt.Key_3) chooser.setSlot("lock");
            else if (k === Qt.Key_L && chooser.mode === "walls") chooser.setLockWallpaper();
            else if (k === Qt.Key_R) chooser.randomPick();
            else if (k === Qt.Key_A && chooser.mode === "walls" && Theme.themeId !== "auto") { chooser.showAll = !chooser.showAll; chooser.pickCurrentWall = true; chooser.refreshWalls(); }
            else if (k === Qt.Key_S && chooser.screenNames.length > 1) {
                const opts = [""].concat(chooser.screenNames);
                chooser.output = opts[(opts.indexOf(chooser.output) + 1) % opts.length];
            }
            else return;
            ev.accepted = true;
        }
    }

    // ── everything that floats in the middle ──
    Item {
        id: stage
        anchors.fill: parent
        opacity: chooser.open ? 1 : 0
        scale: chooser.open ? 1 : 0.96
        Behavior on opacity { NumberAnimation { duration: 220 } }
        Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }

        readonly property real blockH: top.height + 22 + chooser.cardH + 22 + info.height + 14 + hints.height
        readonly property real y0: Math.max(16, (height - blockH) / 2)

        // ── top: Wallpapers | Themes switch, filter and screen chips ──
        Row {
            id: top
            anchors.horizontalCenter: parent.horizontalCenter
            y: stage.y0
            spacing: 10

            GlassPill {
                Row {
                    spacing: 2
                    Repeater {
                        model: [{ id: "walls", label: "Wallpapers", cp: Theme.ic.imageMultiple },
                                { id: "themes", label: "Themes", cp: Theme.ic.palette },
                                { id: "fonts", label: "Fonts", cp: Theme.ic.font }]
                        delegate: Chip {
                            required property var modelData
                            cp: modelData.cp
                            text: modelData.label
                            checked: chooser.mode === modelData.id
                            onClicked: Shell.rollerMode = modelData.id
                        }
                    }
                }
            }
            GlassPill {
                visible: chooser.mode === "walls" && Theme.themeId !== "auto"
                Chip {
                    cp: chooser.showAll ? Theme.ic.imageMultiple : Theme.ic.palette
                    text: chooser.showAll ? "All wallpapers" : Theme.themeName + " wallpapers"
                    onClicked: { chooser.showAll = !chooser.showAll; chooser.pickCurrentWall = true; chooser.refreshWalls(); }
                }
            }
            GlassPill {
                visible: chooser.mode === "fonts"
                Row {
                    spacing: 2
                    Repeater {
                        model: [{ id: "ui", label: "Interface", cp: Theme.ic.appWindow },
                                { id: "mono", label: "Terminal", cp: Theme.ic.console },
                                { id: "lock", label: "Lock screen", cp: Theme.ic.lock }]
                        delegate: Chip {
                            required property var modelData
                            cp: modelData.cp
                            text: modelData.label
                            checked: chooser.fontSlot === modelData.id
                            onClicked: chooser.setSlot(modelData.id)
                        }
                    }
                }
            }
            GlassPill {
                visible: chooser.mode === "walls" && chooser.screenNames.length > 1
                Row {
                    spacing: 2
                    Repeater {
                        model: [""].concat(chooser.screenNames)
                        delegate: Chip {
                            required property var modelData
                            cp: modelData === "" ? Theme.ic.monitors : 0
                            text: modelData === "" ? "All screens" : modelData
                            checked: chooser.output === modelData
                            onClicked: chooser.output = modelData
                        }
                    }
                }
            }
        }

        // ── the sliding strip ──
        Item {
            id: strip
            width: parent.width
            height: chooser.cardH
            y: top.y + top.height + 22

            // scroll / swipe to browse
            WheelHandler {
                property real acc: 0
                onWheel: ev => {
                    acc += (ev.angleDelta.y !== 0 ? ev.angleDelta.y : -ev.angleDelta.x);
                    while (acc >= 120) { acc -= 120; chooser.move(-1); }
                    while (acc <= -120) { acc += 120; chooser.move(1); }
                }
            }

            Repeater {
                model: chooser.items
                delegate: Item {
                    id: card
                    required property var modelData
                    required property int index
                    readonly property int rel: chooser.relOf(index)
                    readonly property bool selected: rel === 0
                    readonly property bool shown: Math.abs(rel) <= chooser.reach && chooser.mapped
                    readonly property bool isTheme: chooser.mode === "themes"
                    readonly property bool isFont: chooser.mode === "fonts"
                    readonly property bool isCurrent: isTheme ? !!modelData.active
                                                    : isFont ? modelData.family === chooser.currentFont
                                                    : modelData.path === Theme.wallpaper
                    readonly property string thumb: modelData.thumb || ""
                    readonly property string full: isFont ? "" : isTheme ? (modelData.image || "") : (modelData.path || "")
                    readonly property real cx: strip.width / 2

                    visible: shown
                    x: selected ? cx - chooser.cardW / 2
                       : rel < 0 ? cx - chooser.cardW / 2 + rel * chooser.step
                       : cx + chooser.cardW / 2 + chooser.gap + (rel - 1) * chooser.step
                    y: selected ? 0 : (chooser.cardH - chooser.sliceH) / 2
                    width: selected ? chooser.cardW : chooser.sliceW
                    height: selected ? chooser.cardH : chooser.sliceH
                    z: selected ? 100 : 50 - Math.abs(rel)

                    // the slide: only animate cards that stay on screen (wrapped ones just appear)
                    readonly property bool animate: Math.abs(rel) < chooser.reach
                    Behavior on x { enabled: card.animate; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                    Behavior on width { enabled: card.animate; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                    Behavior on height { enabled: card.animate; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                    Behavior on y { enabled: card.animate; NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

                    // parallelogram corners
                    readonly property real tl: chooser.skew
                    readonly property real tr: width
                    readonly property real br: width - chooser.skew
                    readonly property real bl: 0

                    Loader {
                        anchors.fill: parent
                        active: card.shown
                        sourceComponent: Item {
                            // mask in the slanted shape
                            Item {
                                id: maskShape
                                anchors.fill: parent
                                visible: false
                                layer.enabled: true
                                Shape {
                                    anchors.fill: parent
                                    antialiasing: true
                                    preferredRendererType: Shape.CurveRenderer
                                    ShapePath {
                                        fillColor: "white"
                                        strokeColor: "transparent"
                                        startX: card.tl; startY: 0
                                        PathLine { x: card.tr; y: 0 }
                                        PathLine { x: card.br; y: card.height }
                                        PathLine { x: card.bl; y: card.height }
                                        PathLine { x: card.tl; y: 0 }
                                    }
                                }
                            }

                            Item {
                                anchors.fill: parent
                                layer.enabled: true
                                layer.smooth: true
                                layer.effect: MultiEffect {
                                    maskEnabled: true
                                    maskSource: maskShape
                                    maskThresholdMin: 0.3
                                    maskSpreadAtMin: 0.3
                                }

                                Rectangle { anchors.fill: parent; color: Theme.surfaceContainer }
                                // fonts: a live specimen instead of a picture
                                FontCard {
                                    anchors.fill: parent
                                    visible: card.isFont
                                    entry: card.isFont ? card.modelData : null
                                    slot: chooser.fontSlot
                                    selected: card.selected
                                    skew: chooser.skew
                                }
                                Image {
                                    id: thumbImg
                                    anchors.fill: parent
                                    source: chooser.fileUrl(card.thumb)
                                    sourceSize.width: 960
                                    sourceSize.height: 600
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    smooth: true
                                    opacity: status === Image.Ready ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 160 } }
                                }
                                // full-resolution picture for the big preview
                                Image {
                                    anchors.fill: parent
                                    source: card.selected && chooser.fullIndex === card.index && card.full !== "" ? chooser.fileUrl(card.full) : ""
                                    sourceSize.width: Math.ceil(chooser.cardW * 1.5)
                                    sourceSize.height: Math.ceil(chooser.cardH * 1.5)
                                    fillMode: Image.PreserveAspectCrop
                                    asynchronous: true
                                    smooth: true
                                    mipmap: true
                                    cache: false
                                    opacity: status === Image.Ready ? 1 : 0
                                    Behavior on opacity { NumberAnimation { duration: 200 } }
                                }
                                // themes: the palette as a band along the bottom of the big card
                                Row {
                                    visible: card.isTheme && card.selected && (card.modelData.swatches || []).length > 0
                                    anchors.bottom: parent.bottom
                                    x: chooser.skew * 0.5
                                    width: parent.width - chooser.skew
                                    height: 10
                                    Repeater {
                                        model: card.modelData.swatches || []
                                        delegate: Rectangle {
                                            required property var modelData
                                            width: parent.width / Math.max(1, (card.modelData.swatches || []).length)
                                            height: 10
                                            color: modelData
                                        }
                                    }
                                }
                                // dim the slices that aren't selected
                                Rectangle {
                                    anchors.fill: parent
                                    color: "#000000"
                                    opacity: card.selected ? 0 : (cardMouse.containsMouse ? 0.18 : 0.42)
                                    Behavior on opacity { NumberAnimation { duration: 200 } }
                                }
                            }

                            // outline
                            Shape {
                                anchors.fill: parent
                                antialiasing: true
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    fillColor: "transparent"
                                    strokeColor: card.selected ? Theme.primary : Qt.rgba(1, 1, 1, 0.22)
                                    strokeWidth: card.selected ? 3 : 1
                                    startX: card.tl; startY: 0
                                    PathLine { x: card.tr; y: 0 }
                                    PathLine { x: card.br; y: card.height }
                                    PathLine { x: card.bl; y: card.height }
                                    PathLine { x: card.tl; y: 0 }
                                }
                            }

                            // "in use" badge
                            Rectangle {
                                visible: card.isCurrent
                                x: card.selected ? card.width - width - chooser.skew - 14 : (card.width - width) / 2 + chooser.skew * 0.1
                                y: card.selected ? 14 : 10
                                width: card.selected ? badgeRow.implicitWidth + 20 : 22
                                height: 22
                                radius: 11
                                color: Theme.primary
                                Row {
                                    id: badgeRow
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Icon { anchors.verticalCenter: parent.verticalCenter; cp: Theme.ic.check; size: 13; color: Theme.fgPrimary }
                                    Label { anchors.verticalCenter: parent.verticalCenter; visible: card.selected; text: "In use"; size: 11.5; bold: true; color: Theme.fgPrimary }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: cardMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: card.selected ? chooser.apply(false) : chooser.select(card.index)
                    }
                }
            }

            // empty / loading
            GlassPill {
                visible: chooser.count === 0
                anchors.centerIn: parent
                Label {
                    leftPadding: 8; rightPadding: 8
                    text: chooser.loading ? "Loading…"
                        : chooser.mode === "themes" ? "No themes found"
                        : chooser.mode === "fonts" ? "Loading fonts…"
                        : "No wallpapers here yet. Add images to ~/Pictures/Wallpapers"
                    size: 13
                    color: Theme.fgSurface
                }
            }
        }

        // ── info: name, details, palette ──
        GlassPill {
            id: info
            anchors.horizontalCenter: parent.horizontalCenter
            y: strip.y + strip.height + 22
            visible: chooser.count > 0
            pad: 18
            readonly property var cur: chooser.items[chooser.sel] || null

            Row {
                spacing: 14
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 1
                    Label {
                        text: info.cur ? info.cur.name : ""
                        size: 17
                        bold: true
                        color: Theme.fgSurface
                        width: Math.min(implicitWidth, chooser.cardW * 0.7)
                    }
                    Label {
                        text: chooser.busyText !== "" ? chooser.busyText
                              : chooser.mode === "themes"
                              ? (info.cur ? (info.cur.desc || "") : "")
                              : chooser.mode === "fonts"
                              ? (info.cur ? ({ ui: "Interface", mono: "Terminal", lock: "Lock screen" }[chooser.fontSlot]
                                   + "  ·  " + (info.cur.installed ? "installed" : "not installed, downloads when applied")
                                   + "  ·  " + (chooser.sel + 1) + " of " + chooser.count) : "")
                              : (chooser.sel + 1) + " of " + chooser.count
                                + (chooser.output !== "" ? "  ·  " + chooser.output : (chooser.screenNames.length > 1 ? "  ·  all screens" : ""))
                        size: 12
                        color: Theme.fgSurfaceVariant
                    }
                }
                Row {
                    visible: chooser.mode === "themes" && info.cur && (info.cur.swatches || []).length > 0
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: -6
                    Repeater {
                        model: info.cur ? (info.cur.swatches || []) : []
                        delegate: Rectangle {
                            required property var modelData
                            width: 22; height: 22; radius: 11
                            color: modelData
                            border.width: 2
                            border.color: Theme.surfaceContainer
                        }
                    }
                }
            }
        }

        // ── key hints ──
        Row {
            id: hints
            anchors.horizontalCenter: parent.horizontalCenter
            y: info.y + info.height + 14
            spacing: 16
            Repeater {
                model: chooser.mode === "fonts" ? [
                    { k: "← →", t: "browse" },
                    { k: "1 2 3", t: "interface · terminal · lock" },
                    { k: "Enter", t: "apply" },
                    { k: "Space", t: "try" },
                    { k: "Tab", t: "wallpapers" },
                    { k: "Esc", t: "close" }
                ] : [
                    { k: "← →", t: "browse" },
                    { k: "Enter", t: "apply" },
                    { k: "Space", t: "try" },
                    { k: "Tab", t: chooser.mode === "themes" ? "fonts" : "themes" },
                    { k: "R", t: "random" },
                    { k: "L", t: chooser.mode === "walls" ? "lock screen" : "" },
                    { k: "Esc", t: "close" }
                ].filter(h => h.t !== "")
                delegate: Row {
                    required property var modelData
                    spacing: 6
                    Rectangle {
                        anchors.verticalCenter: parent.verticalCenter
                        height: 20
                        width: keyLabel.implicitWidth + 12
                        radius: 6
                        color: Theme.alpha(Theme.surfaceContainerHighest, 0.85)
                        Label { id: keyLabel; anchors.centerIn: parent; text: modelData.k; size: 10.5; bold: true; color: Theme.fgSurface }
                    }
                    Label {
                        anchors.verticalCenter: parent.verticalCenter
                        text: modelData.t
                        size: 11.5
                        color: "#ffffff"
                        opacity: 0.85
                        style: Text.Outline
                        styleColor: "#60000000"
                    }
                }
            }
        }
    }
}
