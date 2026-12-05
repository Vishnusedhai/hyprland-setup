pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// ── Weather for WEATHER_CITY (Open-Meteo, no key) via scripts/weather.sh ──
// Cached on disk, so the dashboard shows the last forecast during power or net cuts.
Singleton {
    id: w
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/weather.sh"

    property var data: ({})
    readonly property bool configured: Settings.weatherCity !== ""
    readonly property bool ready: !!(data && data.current)
    readonly property bool stale: !!(data && data.stale)
    readonly property string error: data && data.error ? data.error : ""
    readonly property string city: data && data.city ? data.city : Settings.weatherCity
    readonly property string unit: data && data.tempUnit ? data.tempUnit : "°"
    readonly property var current: ready ? data.current : null
    readonly property var days: ready && data.daily ? data.daily : []
    readonly property real lat: data && data.lat !== undefined ? data.lat : NaN
    readonly property real lon: data && data.lon !== undefined ? data.lon : NaN

    function temp(v) { return v === undefined || v === null ? "–" : Math.round(v) + "°"; }

    // WMO weather codes → [label, day icon, night icon]
    function info(code, isDay) {
        const c = code | 0;
        const t = c === 0 ? ["Clear", "wSunny", "wNight"]
                : c <= 2 ? ["Partly cloudy", "wPartly", "wNight"]
                : c === 3 ? ["Cloudy", "wCloudy", "wCloudy"]
                : c <= 48 ? ["Fog", "wFog", "wFog"]
                : c <= 57 ? ["Drizzle", "wRain", "wRain"]
                : c <= 67 ? (c >= 65 || c === 63 ? ["Rain", "wPour", "wPour"] : ["Light rain", "wRain", "wRain"])
                : c <= 77 ? ["Snow", "wSnow", "wSnow"]
                : c <= 82 ? ["Showers", "wPour", "wPour"]
                : c <= 86 ? ["Snow showers", "wSnow", "wSnow"]
                : ["Thunderstorm", "wStorm", "wStorm"];
        return { label: t[0], icon: Theme.ic[isDay === false ? t[2] : t[1]] };
    }
    function dayName(iso, i) {
        if (i === 0) return "Today";
        const d = new Date(iso + "T12:00:00");
        return isNaN(d) ? iso : Qt.formatDate(d, "ddd");
    }

    function refresh(force) {
        if (proc.running) return;
        proc.command = force ? [script, "--force"] : [script];
        proc.running = true;
    }
    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: { try { w.data = JSON.parse(this.text) || {}; } catch (e) {} }
        }
    }
    // read the cache straight away (fast first paint), then ask the script
    FileView {
        path: Quickshell.env("HOME") + "/.cache/hyprisland/weather.json"
        printErrors: false
        onLoaded: { try { if (!w.ready) w.data = JSON.parse(text()) || {}; } catch (e) {} }
    }
    Timer { interval: 30 * 60000; running: w.configured; repeat: true; triggeredOnStart: true; onTriggered: w.refresh(false) }
    Connections {
        target: Settings
        function onWeatherCityChanged() { if (Settings.weatherCity) w.refresh(true); else w.data = {}; }
        function onWeatherUnitsChanged() { w.refresh(true); }
    }
}
