pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "sun.js" as Sun

// ── Things that happen by the clock ──
//  • AUTO_DARK=1: light mode from sunrise, dark mode from sunset (worked out offline from your
//    weather city, or LATITUDE/LONGITUDE, else LIGHT_AT / DARK_AT, default 07:00 / 19:00).
//    Switch by hand and it holds until the next sunrise/sunset.
//    Runs inside the shell, so after a power cut the right mode is applied as soon as you log in.
//  • WALL_ROTATE=<minutes>: next wallpaper every N minutes (0 = off).
Singleton {
    id: sc
    readonly property string scripts: Quickshell.env("HOME") + "/.config/hypr/scripts/"

    readonly property real lat: { const v = parseFloat(Settings.get("LATITUDE", "")); return isNaN(v) ? Weather.lat : v; }
    readonly property real lon: { const v = parseFloat(Settings.get("LONGITUDE", "")); return isNaN(v) ? Weather.lon : v; }
    property var plan: ({ mode: "dark", next: 0 })
    property string applying: ""            // a mode we asked theme.sh for (not a manual switch)
    property var override: null             // { mode, until }

    function evaluate() {
        if (!Settings.autoDark) return;
        const now = Date.now();
        plan = Sun.schedule({ lat: isNaN(lat) ? null : lat, lon: lon, lightAt: Settings.get("LIGHT_AT", "07:00"), darkAt: Settings.get("DARK_AT", "19:00") }, now);
        if (override && now >= override.until) { override = null; saveOverride(); }
        if (!override && Theme.themeMode !== plan.mode && applying !== plan.mode) {
            applying = plan.mode;
            Quickshell.execDetached([scripts + "theme.sh", "set-mode", plan.mode, "--auto"]);
            applyingTimeout.restart();
        }
        // wake up at the next change (capped: timers drift across suspend)
        tick.interval = Math.max(5000, Math.min(plan.next - now + 2000, 15 * 60000));
        tick.restart();
    }
    Timer { id: tick; onTriggered: sc.evaluate() }
    Timer { id: applyingTimeout; interval: 60000; onTriggered: sc.applying = "" }
    Timer { interval: 60000; running: Settings.autoDark; repeat: true; onTriggered: if (Math.abs(Date.now() - sc.lastCheck) > 120000) sc.evaluate() }
    property real lastCheck: Date.now()
    onPlanChanged: lastCheck = Date.now()

    // a mode change we didn't ask for = you switched by hand → keep it until the next change
    Connections {
        target: Theme
        function onThemeModeChanged() {
            if (!Settings.autoDark) return;
            if (Theme.themeMode === sc.applying) { sc.applying = ""; return; }
            if (Theme.themeMode !== sc.plan.mode && sc.plan.next > Date.now()) {
                sc.override = { mode: Theme.themeMode, until: sc.plan.next };
                sc.saveOverride();
            } else if (sc.override) { sc.override = null; sc.saveOverride(); }
        }
    }
    Connections {
        target: Settings
        function onAutoDarkChanged() { if (Settings.autoDark) { sc.override = null; sc.saveOverride(); sc.evaluate(); } }
    }
    Connections { target: Weather; function onLatChanged() { sc.evaluate(); } }

    property bool loaded: false
    function saveOverride() { if (loaded) store.setText(JSON.stringify(override || {})); }
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/hyprisland/daynight.json"
        printErrors: false
        onLoaded: {
            try { const o = JSON.parse(text()); sc.override = o && o.mode && o.until > Date.now() ? o : null; } catch (e) {}
            sc.loaded = true;
            startDelay.restart();
        }
        onLoadFailed: { sc.loaded = true; startDelay.restart(); }
    }
    // give the theme state a moment to load before deciding anything
    Timer { id: startDelay; interval: 4000; onTriggered: sc.evaluate() }

    // ── wallpaper rotation ──
    Timer {
        interval: Math.max(1, Settings.wallRotate) * 60000
        running: Settings.wallRotate > 0
        repeat: true
        onTriggered: Quickshell.execDetached(["env", "QUIET=1", sc.scripts + "wallpaper.sh", "next"])
    }
}
