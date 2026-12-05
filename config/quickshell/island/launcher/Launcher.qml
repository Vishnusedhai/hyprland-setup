import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import qs.services
import qs.components
import "search.js" as S
import "../services/timefmt.js" as TF

// ╭──────────────────────────────────────────────────────────────╮
// │  Spotlight-style search (Super+Space). One box for:           │
// │    apps · calculator (=) · files (/) · clipboard (;)          │
// │    emoji (:) · web (?) · commands (>) · colors (#)            │
// │  Typing without a prefix mixes apps, commands, a calculator   │
// │  answer and "search the web".                                 │
// ╰──────────────────────────────────────────────────────────────╯
PanelWindow {
    id: L
    readonly property bool open: Shell.launcherOpen
    readonly property string home: Quickshell.env("HOME")
    readonly property string scripts: home + "/.config/hypr/scripts/"
    readonly property string cacheDir: home + "/.cache/hyprisland"

    // the screen is chosen when it opens, so it doesn't jump between monitors while typing
    property var targetScreen: null
    screen: targetScreen

    property string text: ""
    readonly property var parsed: S.parsePrefix(text)
    readonly property string mode: parsed.mode
    readonly property string query: parsed.query
    property int sel: 0
    property var rows: []

    // ── open / close ──
    property bool mapped: false
    onOpenChanged: {
        if (open) {
            const want = Shell.focusedScreen;
            targetScreen = Quickshell.screens.find(s => s.name === want) || Quickshell.screens[0];
            unmapTimer.stop();
            mapped = true;
            text = Shell.launcherPrefix;
            input.text = text;
            sel = 0;
            clipProc.running = true;
            colorsFile.reload();
            focusTimer.restart();
            rebuild();
        } else unmapTimer.restart();
    }
    Timer { id: unmapTimer; interval: 220; onTriggered: L.mapped = false }
    Timer { id: focusTimer; interval: 40; onTriggered: { input.forceActiveFocus(); input.cursorPosition = input.text.length; } }
    function close() { Shell.launcherOpen = false; }

    visible: mapped
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "hyprisland-launcher"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    color: "transparent"

    // ── apps (+ usage counts) ──
    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .map(e => ({ id: e.id, name: e.name, genericName: e.genericName, keywords: e.keywords, comment: e.comment, icon: e.icon, entry: e }))
    property var usage: ({})
    FileView {
        id: usageFile
        path: L.home + "/.local/state/hyprisland/launcher-usage.json"
        printErrors: false
        onLoaded: { try { L.usage = JSON.parse(text()) || {}; } catch (e) { L.usage = {}; } }
    }
    Timer { id: saveUsage; interval: 1500; onTriggered: { usageFile.setText(JSON.stringify(L.usage)); } }
    function bump(id) {
        const u = Object.assign({}, usage);
        u[id] = (u[id] || 0) + 1;
        usage = u;
        saveUsage.restart();
    }

    // ── calculator: qalc, offline (no exchange-rate downloads) ──
    property string calcResult: ""
    property string calcFor: ""
    // run a command on a Process; if the last one is still going, stop it and start this one when it exits
    function runLatest(proc, cmd) {
        if (proc.running) { proc.pending = cmd; proc.running = false; }
        else { proc.pending = null; proc.command = cmd; proc.running = true; }
    }
    function startPending(proc) {
        if (!proc.pending) return;
        const cmd = proc.pending; proc.pending = null;
        proc.command = cmd; proc.running = true;
    }
    Process {
        id: calcProc
        property var pending: null
        onExited: L.startPending(calcProc)
        stdout: StdioCollector {
            onStreamFinished: {
                const r = this.text.trim().split("\n").pop();
                L.calcResult = r && !/error|warning/i.test(r) ? r : "";
                L.rebuild();
            }
        }
    }
    Timer {
        id: calcDebounce
        interval: 120
        onTriggered: {
            const expr = L.query;
            if (!expr) { L.calcResult = ""; L.rebuild(); return; }
            L.calcFor = expr;
            L.runLatest(calcProc, ["qalc", "-t", "-m", "500", "-s", "upxrates 0", expr]);
        }
    }

    // ── files: fd in $HOME ──
    property var files: []
    Process {
        id: filesProc
        property var pending: null
        onExited: L.startPending(filesProc)
        stdout: SplitParser {
            onRead: line => { if (L.files.length < 40) L.files = L.files.concat([line]); filesRebuild.restart(); }
        }
    }
    Timer { id: filesRebuild; interval: 60; onTriggered: L.rebuild() }
    Timer {
        id: filesDebounce
        interval: 200
        onTriggered: {
            L.files = [];
            if (L.query.length < 2) { filesProc.pending = null; filesProc.running = false; L.rebuild(); return; }
            L.runLatest(filesProc, ["fd", "--max-results", "40", "--absolute-path", "--exclude", ".git", "--exclude", "node_modules",
                                    "--exclude", ".cache", "--fixed-strings", "--ignore-case", "--", L.query, L.home]);
        }
    }

    // ── clipboard: cliphist + lazily decoded thumbnails ──
    property var clips: []
    Process {
        id: clipProc
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of this.text.split("\n")) {
                    const c = S.parseCliphist(line);
                    if (c) out.push(c);
                    if (out.length >= 200) break;
                }
                L.clips = out;
                if (L.mode === "clipboard") L.rebuild();
            }
        }
    }
    property var thumbs: ({})       // id → file path once decoded
    property var thumbQueue: []
    function wantThumb(c) {
        if (!c || !c.image || thumbs[c.id] || thumbQueue.some(q => q.id === c.id)) return;
        thumbQueue = thumbQueue.concat([c]);
        pumpThumbs();
    }
    function pumpThumbs() {
        if (thumbProc.running || thumbQueue.length === 0) return;
        const c = thumbQueue[0];
        thumbProc.cur = c;
        thumbProc.path = cacheDir + "/cliphist/" + c.id + "." + c.image.format;
        thumbProc.command = ["sh", "-c", 'mkdir -p "${2%/*}"; [ -s "$2" ] || cliphist decode "$1" > "$2"', "sh", c.id, thumbProc.path];
        thumbProc.running = true;
    }
    Process {
        id: thumbProc
        property var cur: null
        property string path: ""
        onExited: {
            if (cur) { const t = Object.assign({}, L.thumbs); t[cur.id] = path; L.thumbs = t; }
            L.thumbQueue = L.thumbQueue.slice(1);
            L.pumpThumbs();
        }
    }

    // ── emoji (bundled list) ──
    property var emoji: []
    FileView {
        path: Qt.resolvedUrl("emoji.json").toString().replace("file://", "")
        onLoaded: { try { L.emoji = JSON.parse(text()); } catch (e) {} }
    }

    // ── color picker history (scripts/colorpick.sh) ──
    property var colors: []
    FileView {
        id: colorsFile
        path: L.cacheDir + "/colors.json"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: { try { L.colors = JSON.parse(text()) || []; } catch (e) { L.colors = []; } }
    }

    // ── commands ──
    readonly property var commands: [
        { name: "Lock screen", keys: "lock", cp: Theme.ic.lock, run: [scripts + "lock.sh"] },
        { name: "Overview", keys: "windows workspaces mission control expose", cp: Theme.ic.overview, fn: () => Shell.toggleOverview() },
        { name: "Wallpapers", keys: "background picture", cp: Theme.ic.wallpaper, fn: () => Shell.toggleRoller("walls") },
        { name: "Themes", keys: "colors theme", cp: Theme.ic.palette, fn: () => Shell.toggleRoller("themes") },
        { name: "Fonts", keys: "typeface font", cp: Theme.ic.font, fn: () => Shell.toggleRoller("fonts") },
        { name: "Light / dark mode", keys: "dark light theme mode", cp: Theme.ic.sunMoon, run: [scripts + "theme.sh", "toggle-mode"] },
        { name: "Timer 25 min (Pomodoro)", keys: "pomodoro focus study timer", cp: Theme.ic.hourglass, fn: () => Timers.startPomodoro() },
        { name: "Timer 5 min", keys: "timer countdown", cp: Theme.ic.timerOutline, fn: () => Timers.startTimer(5 * 60, "5 min timer") },
        { name: "Timer 10 min", keys: "timer countdown", cp: Theme.ic.timerOutline, fn: () => Timers.startTimer(10 * 60, "10 min timer") },
        { name: "Stopwatch", keys: "stopwatch time", cp: Theme.ic.timer, fn: () => Timers.startStopwatch() },
        { name: "Copy text from screen", keys: "ocr text recognize scan", cp: Theme.ic.ocr, run: [scripts + "ocr.sh"] },
        { name: "Copy + translate text from screen", keys: "ocr translate", cp: Theme.ic.translate, run: [scripts + "ocr.sh", "--translate"] },
        { name: "Pick a color", keys: "color picker eyedropper", cp: Theme.ic.eyedropper, run: [scripts + "colorpick.sh"] },
        { name: "Screenshot (area)", keys: "screenshot capture", cp: Theme.ic.screenshot, run: [scripts + "screenshot.sh", "area"] },
        { name: "Drop-down terminal", keys: "scratchpad terminal", cp: Theme.ic.console, fn: () => Hypr.toggleSpecial("term") },
        { name: "Notes", keys: "scratchpad notes", cp: Theme.ic.note, fn: () => Hypr.toggleSpecial("notes") },
        { name: "Send a file to phone", keys: "kde connect phone share", cp: Theme.ic.send, fn: () => Phone.pickAndShare() },
        { name: "Ring my phone", keys: "find phone kde connect", cp: Theme.ic.ring, fn: () => Phone.ring() },
        { name: "Send clipboard to phone", keys: "phone clipboard kde connect", cp: Theme.ic.clipboard, fn: () => Phone.sendClipboard() },
        { name: "Ping phone", keys: "phone kde connect hello", cp: Theme.ic.phone, fn: () => Phone.ping() },
        { name: "Pair a phone (KDE Connect)", keys: "phone pair kde connect android", cp: Theme.ic.phone, fn: () => Phone.pair() },
        { name: "Set weather city", keys: "weather city location", cp: Theme.ic.wPartly, fn: () => Shell.toggleLauncher("city ") },
        { name: "Cancel all timers", keys: "timer stop cancel", cp: Theme.ic.close, fn: () => Timers.cancelAll() },
        { name: "Update system", keys: "upgrade pacman yay", cp: Theme.ic.download, fn: () => Updates.run() },
        { name: "Take a snapshot", keys: "snapshot backup btrfs", cp: Theme.ic.snapshot, run: [scripts + "snapshots.sh", "create", "from search"] },
        { name: "Game mode", keys: "game performance", cp: Theme.ic.game, run: [scripts + "gamemode.sh"] },
        { name: "Night light", keys: "night light warm", cp: Theme.ic.night, run: [scripts + "nightlight.sh"] },
        { name: "Do not disturb", keys: "dnd focus silence", cp: Theme.ic.bellOff, fn: () => { Notifs.dnd = !Notifs.dnd; } },
        { name: "Clear clipboard history", keys: "clipboard wipe", cp: Theme.ic.trash, run: ["cliphist", "wipe"] },
        { name: "Keybinds", keys: "shortcuts help keys", cp: Theme.ic.info, run: [scripts + "keybinds.sh"] },
        { name: "Restart the shell", keys: "reload restart bar", cp: Theme.ic.refresh, run: [scripts + "restart-ui.sh"] },
        { name: "Log out", keys: "logout exit", cp: Theme.ic.logout, run: [scripts + "session-action.sh", "logout"], confirm: true },
        { name: "Sleep", keys: "suspend", cp: Theme.ic.sleep, run: [scripts + "session-action.sh", "suspend"] },
        { name: "Restart", keys: "reboot", cp: Theme.ic.restart, run: [scripts + "session-action.sh", "reboot"], confirm: true },
        { name: "Shut down", keys: "power off shutdown", cp: Theme.ic.power, run: [scripts + "session-action.sh", "poweroff"], confirm: true }
    ]
    property string confirming: ""

    // ── build the result list ──
    onTextChanged: {
        sel = 0; confirming = "";
        if (mode === "calc" || (mode === "all" && S.isMathy(query))) calcDebounce.restart(); else calcResult = "";
        if (mode === "files") filesDebounce.restart();
        rebuild();
    }
    function rebuild() {
        const q = query, out = [];
        const app = a => ({ kind: "app", key: "app:" + a.app.id, title: a.app.name, sub: a.app.genericName || a.app.comment || "", icon: a.app.icon, data: a.app });
        const cmd = c => ({ kind: "cmd", key: "cmd:" + c.name, title: c.name, sub: confirming === c.name ? "Press Enter again to confirm" : "", cp: c.cp, data: c });
        // "timer 10m", "t 1:30", "pomodoro"
        const tm = new RegExp("^(?:timer|t)\\s+(.+)$", "i").exec(q);
        if (tm && (mode === "all" || mode === "commands")) {
            const sec = TF.parseDuration(tm[1]);
            out.push(sec > 0 ? { kind: "timer", key: "timer", title: "Start a " + TF.human(sec) + " timer", sub: "Enter to start", cp: Theme.ic.timerOutline, data: sec }
                             : { kind: "hint", key: "hint", title: "Timer: try 10m, 1h30m, 90s or 1:30", cp: Theme.ic.timerOutline });
        }
        // "city Kathmandu, Nepal" → weather city
        const cm = new RegExp("^(?:city|weather)\\s+(.+)$", "i").exec(q);
        if (cm && mode === "all") {
            out.push({ kind: "city", key: "city", title: "Use “" + cm[1].trim() + "” for the weather", sub: "Enter to save  ·  sunrise/sunset for light/dark mode come from it too", cp: Theme.ic.wPartly, data: cm[1].trim() });
            rows = out; return;
        }
        if (mode === "all") {
            if (calcResult && !tm && S.isMathy(q)) out.push({ kind: "calc", key: "calc", title: calcResult, sub: "= " + q + "   ·   Enter copies", cp: Theme.ic.calc });
            S.rankApps(q, apps, usage, q ? 7 : 8).forEach(a => out.push(app(a)));
            if (q) {
                S.rank(q, commands, c => [[c.name, 1], [c.keys, 0.6]], 3).forEach(c => out.push(cmd(c)));
                out.push({ kind: "web", key: "web", title: S.looksLikeUrl(q) ? "Open " + q : "Search the web for “" + q + "”", sub: "", cp: Theme.ic.web, data: q });
            }
        } else if (mode === "calc") {
            out.push({ kind: "calc", key: "calc", title: calcResult || (q ? "…" : "Type a sum, e.g. 12% of 4500 or 5 km to miles"), sub: q ? "= " + q : "", cp: Theme.ic.calc });
        } else if (mode === "files") {
            if (q.length < 2) out.push({ kind: "hint", key: "hint", title: "Type at least 2 letters to search your files", cp: Theme.ic.folder });
            files.forEach(f => out.push({ kind: "file", key: "file:" + f, title: f.split("/").filter(x => x).pop(), sub: f.replace(home, "~"), cp: f.endsWith("/") ? Theme.ic.folder : Theme.ic.file, data: f }));
        } else if (mode === "clipboard") {
            const list = q ? clips.filter(c => !c.image && c.preview.toLowerCase().indexOf(q.toLowerCase()) >= 0) : clips;
            list.slice(0, 60).forEach(c => out.push({ kind: "clip", key: "clip:" + c.id, title: c.image ? "Image  ·  " + c.image.w + "×" + c.image.h : c.preview, sub: c.image ? c.image.size : "", cp: c.image ? Theme.ic.image : Theme.ic.clipboard, data: c }));
            if (!list.length) out.push({ kind: "hint", key: "hint", title: "Clipboard history is empty", cp: Theme.ic.clipboard });
        } else if (mode === "emoji") {
            S.rank(q, emoji, e => [[e[1], 1], [e[2], 0.8], [e[3], 0.3]], 64).forEach(e => out.push({ kind: "emoji", key: "emoji:" + e[0], title: e[0], sub: e[1], data: e[0] }));
        } else if (mode === "web") {
            out.push({ kind: "web", key: "web", title: q ? "Search the web for “" + q + "”" : "Type what to search for", cp: Theme.ic.web, data: q });
        } else if (mode === "commands") {
            S.rank(q, commands, c => [[c.name, 1], [c.keys, 0.6]]).forEach(c => out.push(cmd(c)));
        } else if (mode === "colors") {
            out.push({ kind: "cmd", key: "pick", title: "Pick a color from the screen", cp: Theme.ic.eyedropper, data: commands.find(c => c.name === "Pick a color") });
            colors.forEach(h => { const f = S.colorFormats(h); if (f) out.push({ kind: "color", key: "color:" + h, title: f.hex, sub: f.rgb + "   " + f.hsl, color: f.hex, data: f }); });
        }
        rows = out;
        if (sel >= rows.length) sel = Math.max(0, rows.length - 1);
    }

    // ── activate ──
    function activate(row, alt) {
        if (!row) return;
        switch (row.kind) {
        case "app": {
            const e = row.data.entry;
            bump(row.data.id);
            const cmd = e.runInTerminal ? ["kitty", "-e"].concat(e.command) : e.command;
            Quickshell.execDetached({ command: cmd, workingDirectory: e.workingDirectory || home });
            Sfx.play("launch");
            close(); break;
        }
        case "timer":
            Timers.startTimer(row.data);
            close(); break;
        case "city":
            Settings.set("WEATHER_CITY", row.data);
            Shell.toast(Theme.ic.wPartly, "Weather", row.data, "ok");
            close(); break;
        case "calc":
            if (calcResult) Quickshell.execDetached(["wl-copy", "--", calcResult]);
            close(); break;
        case "file":
            Quickshell.execDetached(["xdg-open", alt ? row.data.replace(/\/[^/]*\/?$/, "") || "/" : row.data]);
            close(); break;
        case "clip":
            Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", row.data.id]);
            close(); break;
        case "emoji":
            close();
            typeLater.value = row.data; typeLater.restart(); break;
        case "web":
            Qt.openUrlExternally(S.looksLikeUrl(row.data) ? (/^https?:/.test(row.data) ? row.data : "https://" + row.data) : S.webUrl(Settings.searchEngine, row.data));
            close(); break;
        case "color":
            Quickshell.execDetached(["wl-copy", "--", alt ? row.data.rgb : row.data.hex]);
            close(); break;
        case "cmd": {
            const c = row.data;
            if (c.confirm && confirming !== c.name) { confirming = c.name; rebuild(); return; }
            close();
            if (c.fn) cmdLater.fn = c.fn; else cmdLater.fn = () => Quickshell.execDetached(c.run);
            cmdLater.restart(); break;
        }
        }
    }
    // emoji are typed into the window you were in, after the launcher has let go of the keyboard
    Timer { id: typeLater; property string value: ""; interval: 140; onTriggered: Quickshell.execDetached(["sh", "-c", 'printf %s "$1" | wl-copy; command -v wtype >/dev/null && wtype -- "$1"', "sh", value]) }
    Timer { id: cmdLater; property var fn: null; interval: 120; onTriggered: if (fn) fn() }
    function deleteClip(row) {
        if (!row || row.kind !== "clip") return;
        Quickshell.execDetached(["sh", "-c", 'printf "%s\\t\\n" "$1" | cliphist delete', "sh", row.data.id]);
        clips = clips.filter(c => c.id !== row.data.id);
        rebuild();
    }

    // ── UI ──
    MouseArea { anchors.fill: parent; onClicked: L.close() }

    Rectangle {
        id: panel
        readonly property bool grid: L.mode === "emoji"
        width: Math.min(parent.width - 48, 700)
        x: (parent.width - width) / 2
        y: Math.round(parent.height * 0.17)
        height: content.implicitHeight + 24
        radius: 26
        color: Theme.glassPanel
        border.width: 1
        border.color: Theme.glassEdge
        opacity: L.open ? 1 : 0
        scale: L.open ? 1 : 0.97
        transformOrigin: Item.Top
        Behavior on opacity { Anim { token: "effectsDefault" } }
        Behavior on scale { Anim { token: "spatialFast" } }
        Behavior on height { Anim { token: "spatialDefault" } }
        MouseArea { anchors.fill: parent }   // clicks inside don't close it

        Column {
            id: content
            x: 12; y: 12
            width: parent.width - 24
            spacing: 8

            // search field
            Rectangle {
                width: parent.width
                height: 52
                radius: 18
                color: Theme.alpha(Theme.surfaceContainerHighest, 0.6)
                Icon { id: searchIcon; x: 16; anchors.verticalCenter: parent.verticalCenter; cp: modeIcon(L.mode); size: 22; color: Theme.primary }
                TextInput {
                    id: input
                    anchors.left: searchIcon.right; anchors.leftMargin: 12
                    anchors.right: parent.right; anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    font.family: Theme.font
                    font.pixelSize: 20
                    color: Theme.fgSurface
                    selectionColor: Theme.alpha(Theme.primary, 0.35)
                    clip: true
                    onTextChanged: L.text = text
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        visible: !input.text
                        text: "Search apps, files, clipboard, emoji…"
                        font: input.font
                        color: Theme.alpha(Theme.fgSurfaceVariant, 0.8)
                    }
                    Keys.onPressed: ev => {
                        const n = L.rows.length;
                        const cols = panel.grid ? 8 : 1;
                        if (ev.key === Qt.Key_Escape) { if (input.text) input.text = ""; else L.close(); }
                        else if (ev.key === Qt.Key_Down || (ev.key === Qt.Key_Tab && !panel.grid)) L.sel = Math.min(n - 1, L.sel + cols);
                        else if (ev.key === Qt.Key_Up || ev.key === Qt.Key_Backtab) L.sel = Math.max(0, L.sel - cols);
                        else if (panel.grid && ev.key === Qt.Key_Right) L.sel = Math.min(n - 1, L.sel + 1);
                        else if (panel.grid && ev.key === Qt.Key_Left) L.sel = Math.max(0, L.sel - 1);
                        else if (ev.key === Qt.Key_Return || ev.key === Qt.Key_Enter) L.activate(L.rows[L.sel], ev.modifiers & Qt.ShiftModifier);
                        else if (ev.key === Qt.Key_Delete && L.mode === "clipboard") L.deleteClip(L.rows[L.sel]);
                        else if (ev.key === Qt.Key_Backspace && !input.text && L.mode !== "all") input.text = "";
                        else return;
                        ev.accepted = true;
                    }
                }
            }

            // list
            ListView {
                id: resultList
                visible: !panel.grid
                width: parent.width
                height: Math.min(contentHeight, 8 * 54)
                clip: true
                model: panel.grid ? [] : L.rows
                currentIndex: L.sel
                highlightMoveDuration: 0
                boundsBehavior: Flickable.StopAtBounds
                delegate: Item {
                    id: rowItem
                    required property var modelData
                    required property int index
                    width: resultList.width
                    height: 54
                    readonly property bool current: index === L.sel
                    Component.onCompleted: if (modelData.kind === "clip") L.wantThumb(modelData.data)
                    Rectangle {
                        anchors.fill: parent
                        radius: 16
                        color: rowItem.current ? Theme.alpha(Theme.primary, 0.16) : hover.containsMouse ? Theme.glassHover : "transparent"
                        Behavior on color { CAnim { token: "effectsFast" } }
                    }
                    Item {
                        id: lead
                        x: 10; width: 38; height: 38
                        anchors.verticalCenter: parent.verticalCenter
                        IconImage {
                            anchors.centerIn: parent
                            visible: rowItem.modelData.kind === "app"
                            implicitSize: 34
                            source: visible ? Quickshell.iconPath(rowItem.modelData.icon || "", "application-x-executable") : ""
                            asynchronous: true
                        }
                        Rectangle {
                            anchors.fill: parent
                            visible: rowItem.modelData.kind !== "app" && rowItem.modelData.kind !== "emoji"
                            radius: 12
                            color: rowItem.modelData.color || Theme.alpha(Theme.primary, 0.14)
                            Icon { anchors.centerIn: parent; visible: !rowItem.modelData.color && !clipImg.visible; cp: rowItem.modelData.cp || Theme.ic.search; size: 19; color: Theme.primary }
                            Image {
                                id: clipImg
                                anchors.fill: parent
                                visible: status === Image.Ready
                                source: rowItem.modelData.kind === "clip" && L.thumbs[rowItem.modelData.data.id] ? "file://" + L.thumbs[rowItem.modelData.data.id] : ""
                                sourceSize.width: 96; sourceSize.height: 96
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                            }
                        }
                    }
                    Column {
                        anchors.left: lead.right; anchors.leftMargin: 12
                        anchors.right: kbd.left; anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Label { width: parent.width; text: rowItem.modelData.title; size: 14; bold: rowItem.modelData.kind === "calc"; color: Theme.fgSurface; elide: Text.ElideRight; maximumLineCount: 1 }
                        Label { width: parent.width; visible: text !== ""; text: rowItem.modelData.sub || ""; size: 11.5; color: Theme.fgSurfaceVariant; elide: Text.ElideMiddle; maximumLineCount: 1 }
                    }
                    Icon { id: kbd; anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; visible: rowItem.current; cp: Theme.ic.enter; size: 16; color: Theme.fgSurfaceVariant }
                    MouseArea {
                        id: hover
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onClicked: ev => L.activate(rowItem.modelData, ev.button === Qt.RightButton)
                        onEntered: L.sel = rowItem.index
                    }
                }
            }

            // emoji grid
            GridView {
                id: grid
                visible: panel.grid
                width: parent.width
                height: Math.min(Math.ceil(L.rows.length / 8) * cellHeight, 5 * cellHeight)
                cellWidth: width / 8
                cellHeight: 64
                clip: true
                model: panel.grid ? L.rows : []
                currentIndex: L.sel
                delegate: Item {
                    id: cell
                    required property var modelData
                    required property int index
                    width: grid.cellWidth; height: grid.cellHeight
                    Rectangle {
                        anchors.fill: parent; anchors.margins: 3; radius: 14
                        color: cell.index === L.sel ? Theme.alpha(Theme.primary, 0.18) : emh.containsMouse ? Theme.glassHover : "transparent"
                    }
                    Text { anchors.centerIn: parent; text: cell.modelData.title; font.pixelSize: 30; font.family: "Noto Color Emoji" }
                    MouseArea { id: emh; anchors.fill: parent; hoverEnabled: true; onEntered: L.sel = cell.index; onClicked: L.activate(cell.modelData, false) }
                }
            }
            Label {
                visible: panel.grid && L.rows[L.sel]
                anchors.horizontalCenter: parent.horizontalCenter
                text: L.rows[L.sel] ? L.rows[L.sel].sub : ""
                size: 12
                color: Theme.fgSurfaceVariant
            }

            // prefix hints
            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 14
                Repeater {
                    model: [["=", "calc"], ["/", "files"], [";", "clipboard"], [":", "emoji"], [">", "commands"], ["#", "colors"], ["?", "web"]]
                    delegate: Row {
                        required property var modelData
                        spacing: 5
                        Rectangle {
                            width: 20; height: 20; radius: 6
                            color: L.text.charAt(0) === modelData[0] ? Theme.primary : Theme.alpha(Theme.fgSurface, 0.08)
                            Label { anchors.centerIn: parent; text: modelData[0]; size: 11; bold: true; color: L.text.charAt(0) === modelData[0] ? Theme.fgPrimary : Theme.fgSurface }
                        }
                        Label { anchors.verticalCenter: parent.verticalCenter; text: modelData[1]; size: 11; color: Theme.fgSurfaceVariant }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { input.text = modelData[0]; input.forceActiveFocus(); } }
                    }
                }
            }
        }
    }

    function modeIcon(m) {
        return { calc: Theme.ic.calc, files: Theme.ic.folder, clipboard: Theme.ic.clipboard, emoji: Theme.ic.emoji,
                 web: Theme.ic.web, commands: Theme.ic.arrowRight, colors: Theme.ic.eyedropper }[m] || Theme.ic.search;
    }
}
