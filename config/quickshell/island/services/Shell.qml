pragma Singleton

import QtQuick
import Quickshell
import qs.services

// UI state shared by the bar, island and panels.
Singleton {
    id: s

    readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts/"

    // ── Island ─────────────────────────────────────────────
    property bool expanded: false
    property string page: "home"            // home | notifications | system
    property string expandedScreen: ""      // monitor the island opened on

    function expand(pageName, screenName) {
        popout = "";
        rollerOpen = false;
        page = pageName || "home";
        expandedScreen = screenName || focusedScreen;
        expanded = true;
        if (page === "notifications") Notifs.unread = 0;
    }
    function collapse() { expanded = false; }
    function toggleExpanded(pageName, screenName) {
        if (expanded && (!pageName || page === pageName)) collapse();
        else expand(pageName, screenName);
    }

    // ── Panels under the bar (network, bluetooth, audio, battery, power) ─
    property string popout: ""
    property string popoutScreen: ""
    property real popoutX: 0                 // center x of the clicked bar item

    function togglePopout(name, screenName, x) {
        if (popout === name && popoutScreen === screenName) { popout = ""; return; }
        expanded = false;
        rollerOpen = false;
        popoutScreen = screenName;
        popoutX = x;
        popout = name;
    }
    function closeAll() { popout = ""; expanded = false; rollerOpen = false; launcherOpen = false; overviewOpen = false; }

    // ── Search (Spotlight) ─────────────────────────────────
    property bool launcherOpen: false
    property string launcherPrefix: ""
    function toggleLauncher(prefix) {
        const p = prefix || "";
        if (launcherOpen && launcherPrefix === p) { launcherOpen = false; return; }
        popout = ""; expanded = false; rollerOpen = false; overviewOpen = false;
        launcherPrefix = p;
        if (launcherOpen) { launcherOpen = false; reopen.restart(); } else launcherOpen = true;
    }
    Timer { id: reopen; interval: 30; onTriggered: s.launcherOpen = true }

    // ── Overview (all workspaces, live) ────────────────────
    property bool overviewOpen: false
    function toggleOverview() {
        popout = ""; expanded = false; rollerOpen = false; launcherOpen = false;
        overviewOpen = !overviewOpen;
    }

    // ── Wallpaper sheet ────────────────────────────────────
    property bool rollerOpen: false
    property string rollerMode: "walls"     // walls | themes | fonts
    function toggleRoller(mode) {
        popout = ""; expanded = false; launcherOpen = false; overviewOpen = false;
        const m = mode || "walls";
        if (rollerOpen && rollerMode !== m) { rollerMode = m; return; }
        rollerMode = m;
        rollerOpen = !rollerOpen;
    }

    // ── Which monitor is focused (set by Hyprland in shell.qml) ─
    property string focusedScreen: ""

    // ── Short-lived island "activities" (iPhone style) ─────
    // kind: volume | brightness | mic | workspace | charging | screenshot
    property string activity: ""
    property real activityValue: 0
    property bool activityFlag: false
    property string activityText: ""
    property bool armed: false

    function flash(kind, value, flag, text) {
        if (!armed) return;
        activity = kind;
        activityValue = value;
        activityFlag = !!flag;
        activityText = text || "";
        activityTimer.interval = kind === "workspace" ? 900 : 1700;
        activityTimer.restart();
    }
    Timer { id: activityTimer; interval: 1700; onTriggered: s.activity = "" }
    Timer { interval: 3000; running: true; onTriggered: s.armed = true }

    // ── Toasts: small pill messages from hyprisland itself (theme changed, fonts, game mode ...)
    property var toastData: null          // { cp, title, body, tone }
    function toast(cp, title, body, tone) {
        toastData = { cp: cp, title: title || "", body: body || "", tone: tone || "normal" };
        if (tone === "error" && armed) Sfx.play("error");
        toastTimer.restart();
    }
    Timer { id: toastTimer; interval: 2600; onTriggered: s.toastData = null }

    function run(args) { Quickshell.execDetached(args); }
    function script(name, args) { Quickshell.execDetached([scripts + name].concat(args || [])); }
}
