pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ── ~/.config/hyprisland/settings.env, live ──
// The same file the scripts source (common.sh). Values are plain strings; the typed
// properties below hold the defaults, so a missing key never breaks anything.
Singleton {
    id: st

    readonly property string file: Quickshell.env("HOME") + "/.config/hyprisland/settings.env"
    property var values: ({})

    function get(key, def) { return values[key] !== undefined && values[key] !== "" ? values[key] : def; }
    function flag(key, def) { const v = get(key, def ? "1" : "0"); return v === "1" || v === "true" || v === "yes"; }

    readonly property string searchEngine: get("SEARCH_ENGINE", "duckduckgo")
    readonly property bool sounds: flag("SOUNDS", true)
    readonly property real soundVolume: Math.max(0, Math.min(1, parseFloat(get("SOUND_VOLUME", "0.6")) || 0.6))
    readonly property string weatherCity: get("WEATHER_CITY", "")
    readonly property string weatherUnits: get("WEATHER_UNITS", "metric")
    readonly property bool autoDark: flag("AUTO_DARK", false)
    readonly property int wallRotate: parseInt(get("WALL_ROTATE", "0")) || 0           // minutes, 0 = off
    readonly property bool clock24: flag("CLOCK_24H", true)
    readonly property string terminal: get("TERMINAL", "kitty")
    readonly property int pomodoroMinutes: parseInt(get("POMODORO_MIN", "25")) || 25
    readonly property int breakMinutes: parseInt(get("POMODORO_BREAK", "5")) || 5
    readonly property bool livePreviews: flag("LIVE_PREVIEWS", true)

    // KEY="value" lines; comments and blank lines ignored; quotes stripped
    function parse(t) {
        const out = {};
        const re = new RegExp('^\\s*([A-Z_][A-Z0-9_]*)=(.*)$');
        for (const line of t.split("\n")) {
            const m = re.exec(line);
            if (!m) continue;
            let v = m[2].trim();
            if (v.length >= 2 && (v[0] === '"' || v[0] === "'") && v[v.length - 1] === v[0]) v = v.slice(1, -1);
            out[m[1]] = v;
        }
        return out;
    }

    // set("SOUNDS", "0") → same writer the scripts use, so formats never drift
    function set(key, value) {
        const v = Object.assign({}, values); v[key] = String(value); values = v;
        Quickshell.execDetached(["bash", "-c", 'source "$HOME/.config/hypr/scripts/common.sh" && set_setting "$1" "$2"', "bash", key, String(value)]);
    }

    FileView {
        path: st.file
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: st.values = st.parse(text())
    }
}
