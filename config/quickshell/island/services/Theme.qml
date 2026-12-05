pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Colors (Material You from the wallpaper via matugen), fonts, icons and motion.
// colors.json / fonts.json are watched: the whole shell re-colors live.
Singleton {
    id: t

    readonly property string cacheDir: Quickshell.env("HOME") + "/.cache/hyprisland"

    // ── Material You roles ─────────────────────────────────
    // NOTE: no property may start with "on" + capital letter (Qt 6.12 reads those as
    // signal handlers), so "on primary" etc. are named fgPrimary, fgSurface ...
    property color primary: "#b4c5ff"
    property color fgPrimary: "#1a2d60"
    property color primaryContainer: "#324478"
    property color fgPrimaryContainer: "#dbe1ff"
    property color secondary: "#c1c5dd"
    property color secondaryContainer: "#414659"
    property color fgSecondaryContainer: "#dde1f9"
    property color tertiary: "#e2bbdb"
    property color tertiaryContainer: "#5b3d58"
    property color fgTertiaryContainer: "#ffd6f7"
    property color error: "#ffb4ab"
    property color fgError: "#690005"
    property color surface: "#121318"
    property color surfaceContainerLow: "#1a1b21"
    property color surfaceContainer: "#1e1f25"
    property color surfaceContainerHigh: "#282a2f"
    property color surfaceContainerHighest: "#33353a"
    property color fgSurface: "#e3e2e9"
    property color fgSurfaceVariant: "#c5c6d0"
    property color outline: "#8f909a"
    property color outlineVariant: "#44464f"
    property string wallpaper: ""
    property string themeId: "auto"          // active theme (theme-state.json)
    property string themeName: "Auto"
    property string themeMode: "dark"

    // ── Island: frosted glass tinted with the theme (Hyprland blurs behind it).
    // Only the background is see-through; text and icons stay fully opaque.
    readonly property color islandTint: mix(surface, primary, themeMode === "light" ? 0.06 : 0.10)
    readonly property real islandAlpha: themeMode === "light" ? 0.70 : 0.62
    readonly property color islandBg: alpha(islandTint, islandAlpha)
    readonly property color islandBgExpanded: alpha(islandTint, themeMode === "light" ? 0.84 : 0.80)
    readonly property color islandFg: fgSurface
    readonly property color islandDim: fgSurfaceVariant
    readonly property color islandCard: alpha(fgSurface, 0.07)      // cards inside the island
    readonly property color islandRaised: alpha(fgSurface, 0.12)    // buttons, tracks
    readonly property color islandHover: alpha(fgSurface, 0.20)
    readonly property color islandAccent: primary
    readonly property color green: themeMode === "light" ? "#1f8f3a" : "#34c759"
    readonly property color red: themeMode === "light" ? "#d70015" : "#ff453a"
    readonly property color orange: themeMode === "light" ? "#c75300" : "#ff9f0a"

    // CSS color string for Canvas (keeps the alpha)
    function css(c) { return "rgba(" + Math.round(c.r * 255) + "," + Math.round(c.g * 255) + "," + Math.round(c.b * 255) + "," + c.a.toFixed(3) + ")"; }
    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
    function mix(a, b, k) { return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, 1); }

    Behavior on primary { ColorAnimation { duration: 600 } }
    Behavior on primaryContainer { ColorAnimation { duration: 600 } }
    Behavior on secondaryContainer { ColorAnimation { duration: 600 } }
    Behavior on surface { ColorAnimation { duration: 600 } }
    Behavior on surfaceContainer { ColorAnimation { duration: 600 } }
    Behavior on surfaceContainerHigh { ColorAnimation { duration: 600 } }
    Behavior on surfaceContainerHighest { ColorAnimation { duration: 600 } }
    Behavior on fgSurface { ColorAnimation { duration: 600 } }
    Behavior on fgSurfaceVariant { ColorAnimation { duration: 600 } }

    // ── Type ───────────────────────────────────────────────
    property string font: "Google Sans Flex"
    property string fontMono: "JetBrainsMono Nerd Font"
    readonly property string fontIcon: "Symbols Nerd Font"

    // ── Sizes ──────────────────────────────────────────────
    readonly property int barHeight: 38
    readonly property int barMargin: 8
    readonly property int barRadius: 19                     // full pill
    // Glass: translucent fills; Hyprland blurs what is behind (layer rules in rules.lua)
    readonly property real glassAlpha: themeMode === "light" ? 0.62 : 0.50
    readonly property color glass: alpha(surface, glassAlpha)
    readonly property color glassPanel: alpha(surfaceContainer, themeMode === "light" ? 0.80 : 0.74)
    readonly property color glassEdge: themeMode === "light" ? Qt.rgba(1, 1, 1, 0.55) : Qt.rgba(1, 1, 1, 0.09)
    readonly property color glassChip: alpha(fgSurface, 0.07)
    readonly property color glassHover: alpha(fgSurface, 0.12)
    readonly property int islandTop: barMargin + 4          // island sits inside the bar
    readonly property int islandHeight: barHeight - 8

    // ── Icons (Material Design Icons via Symbols Nerd Font) ─
    readonly property var ic: ({
        arch: 0xF303, launcher: 0xF003B, palette: 0xF03D8, tune: 0xF062E, cog: 0xF0493,
        wifi: 0xF05A9, wifiOff: 0xF05AA, wifi1: 0xF091F, wifi2: 0xF0922, wifi3: 0xF0925, wifi4: 0xF0928,
        wifiLock: 0xF092C, ethernet: 0xF0200,
        bt: 0xF00AF, btOff: 0xF00B2, btConnected: 0xF00B1,
        bell: 0xF009A, bellOff: 0xF009B, clearAll: 0xF039F,
        volHigh: 0xF057E, volMed: 0xF0580, volLow: 0xF057F, volOff: 0xF0581, speaker: 0xF04C3, headphones: 0xF02CB,
        mic: 0xF036C, micOff: 0xF036D,
        brightness: 0xF00DF, sun: 0xF05A8,
        bat10: 0xF007A, bat20: 0xF007B, bat30: 0xF007C, bat40: 0xF007D, bat50: 0xF007E, bat60: 0xF007F,
        bat70: 0xF0080, bat80: 0xF0081, bat90: 0xF0082, batFull: 0xF0079, batCharging: 0xF0084, bolt: 0xF140B,
        power: 0xF0425, lock: 0xF033E, sleep: 0xF04B2, logout: 0xF0343, restart: 0xF0709,
        night: 0xF0594, dark: 0xF050E, game: 0xF0297, coffee: 0xF0176, record: 0xF044A, camera: 0xF0100,
        close: 0xF0156, check: 0xF012C, chevronRight: 0xF0142, chevronDown: 0xF0140, chevronUp: 0xF0143,
        refresh: 0xF0450, play: 0xF040A, pause: 0xF03E4, next: 0xF04AD, prev: 0xF04AE, music: 0xF0387,
        cpu: 0xF061A, memory: 0xF035B, temp: 0xF050F, disk: 0xF02CA, clock: 0xF0150, calendar: 0xF00ED,
        home: 0xF02DC, monitor: 0xF0379, eye: 0xF0208, image: 0xF02E9,
        auto: 0xF0068, shuffle: 0xF049D, imageMultiple: 0xF02F9, sunMoon: 0xF050E, monitors: 0xF0379,
        info: 0xF02FC, alert: 0xF0028, font: 0xF06D6, checkCircle: 0xF05E0, swatch: 0xF08B5, video: 0xF0567,
        download: 0xF01DA, search: 0xF0349, calc: 0xF00EC, folder: 0xF024B, file: 0xF0214, web: 0xF059F,
        emoji: 0xF01F2, clipboard: 0xF0A38, phone: 0xF011C, call: 0xF03F2, hangup: 0xF03F5, timer: 0xF13AB,
        timerOutline: 0xF051B, hourglass: 0xF051F, ocr: 0xF113D, translate: 0xF05CA, eyedropper: 0xF020A,
        overview: 0xF0570, note: 0xF039E, share: 0xF0496, send: 0xF048A, ring: 0xF009E, snapshot: 0xF006F,
        enter: 0xF0311, arrowRight: 0xF0054, doc: 0xF09EE, place: 0xF034E, swap: 0xF04E1, humidity: 0xF058E,
        wind: 0xF059D, thermo: 0xF050F, wCloudy: 0xF0590, wRain: 0xF0597, wSnow: 0xF0598, wStorm: 0xF0593,
        wFog: 0xF0591, wPartly: 0xF0595, wSunny: 0xF0599, wNight: 0xF0594, wPour: 0xF0596, kbdLight: 0xF030C, kbdLightOff: 0xF0310, console: 0xF018D, appWindow: 0xF0614, letterCase: 0xF0B34, trash: 0xF0A79, copy: 0xF018F, wallpaper: 0xF0E09, screenshot: 0xF0E51, plus: 0xF0415
    })

    // Icon for a notification: our own hint, a Theme.ic key, or a freedesktop icon name
    readonly property var iconAliases: ({
        "preferences-desktop-theme": "palette", "preferences-desktop-wallpaper": "wallpaper",
        "preferences-desktop-font": "font", "input-gaming": "game", "weather-clear": "sun",
        "weather-clear-night": "night", "caffeine": "coffee", "dialog-error": "alert",
        "dialog-warning": "alert", "dialog-information": "info", "video-x-generic": "video",
        "system-reboot": "restart", "edit-copy": "copy", "camera-photo": "screenshot",
        "audio-volume-high": "volHigh", "network-wireless": "wifi", "bluetooth": "bt",
        "battery": "batFull", "software-update-available": "download", "user-trash": "trash"
    })
    function iconFor(name) {
        if (!name) return 0;
        if (ic[name] !== undefined) return ic[name];
        const a = iconAliases[name];
        return a && ic[a] !== undefined ? ic[a] : 0;
    }

    function wifiIcon(strength) {
        if (strength >= 0.75) return ic.wifi4;
        if (strength >= 0.5) return ic.wifi3;
        if (strength >= 0.25) return ic.wifi2;
        return ic.wifi1;
    }
    function batteryIcon(pct, charging) {
        if (charging) return ic.batCharging;
        const steps = [ic.bat10, ic.bat20, ic.bat30, ic.bat40, ic.bat50, ic.bat60, ic.bat70, ic.bat80, ic.bat90, ic.batFull];
        return steps[Math.max(0, Math.min(9, Math.floor(pct * 10 - 0.0001)))];
    }
    function volumeIcon(v, muted) {
        if (muted || v <= 0.001) return ic.volOff;
        return v < 0.34 ? ic.volLow : v < 0.67 ? ic.volMed : ic.volHigh;
    }

    // ── Loading ────────────────────────────────────────────
    function applyColors(txt) {
        let c;
        try { c = JSON.parse(txt); } catch (e) { return; }
        const pick = (k, cur) => (c[k] !== undefined && c[k] !== "") ? c[k] : cur;
        primary = pick("primary", primary);
        fgPrimary = pick("on_primary", fgPrimary);
        primaryContainer = pick("primary_container", primaryContainer);
        fgPrimaryContainer = pick("on_primary_container", fgPrimaryContainer);
        secondary = pick("secondary", secondary);
        secondaryContainer = pick("secondary_container", secondaryContainer);
        fgSecondaryContainer = pick("on_secondary_container", fgSecondaryContainer);
        tertiary = pick("tertiary", tertiary);
        tertiaryContainer = pick("tertiary_container", tertiaryContainer);
        fgTertiaryContainer = pick("on_tertiary_container", fgTertiaryContainer);
        error = pick("error", error);
        fgError = pick("on_error", fgError);
        surface = pick("surface", surface);
        surfaceContainerLow = pick("surface_container_low", surfaceContainerLow);
        surfaceContainer = pick("surface_container", surfaceContainer);
        surfaceContainerHigh = pick("surface_container_high", surfaceContainerHigh);
        surfaceContainerHighest = pick("surface_container_highest", surfaceContainerHighest);
        fgSurface = pick("on_surface", fgSurface);
        fgSurfaceVariant = pick("on_surface_variant", fgSurfaceVariant);
        outline = pick("outline", outline);
        outlineVariant = pick("outline_variant", outlineVariant);
        wallpaper = pick("wallpaper", wallpaper);
    }
    function applyFonts(txt) {
        try {
            const f = JSON.parse(txt);
            if (f.ui) font = f.ui;
            if (f.mono) fontMono = f.mono;
        } catch (e) {}
    }

    FileView {
        path: t.cacheDir + "/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: t.applyColors(text())
    }
    FileView {
        path: t.cacheDir + "/theme-state.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const st = JSON.parse(text());
                t.themeId = st.theme || "auto";
                t.themeName = st.name || "Auto";
                t.themeMode = st.mode || "dark";
            } catch (e) {}
        }
    }
    FileView {
        path: t.cacheDir + "/fonts.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: t.applyFonts(text())
    }
}
