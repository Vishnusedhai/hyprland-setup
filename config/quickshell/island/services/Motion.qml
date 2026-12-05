pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ── One motion system for the whole shell ──
// Material 3 Expressive springs, the same table as ~/.config/hyprisland/motion.json and the
// Hyprland springs in modules/look.lua (tests/motion.py keeps the three in sync).
//   spatial*: things that move or resize (slight overshoot)   effects*: fades and colors (no overshoot)
// Settings (settings.env): MOTION_SPEED=1.0 (0.5 slower … 2 faster), REDUCED_MOTION=1 to keep only fades.
Singleton {
    id: m

    readonly property var tokens: ({
        spatialFast:    { bezier: [0.42, 1.67, 0.21, 0.90, 1, 1], ms: 350, spring: 8.2, damping: 0.39 },
        spatialDefault: { bezier: [0.38, 1.21, 0.22, 1.00, 1, 1], ms: 500, spring: 4.0, damping: 0.35 },
        spatialSlow:    { bezier: [0.39, 1.29, 0.35, 0.98, 1, 1], ms: 650, spring: 2.4, damping: 0.28 },
        effectsFast:    { bezier: [0.31, 0.94, 0.34, 1.00, 1, 1], ms: 150 },
        effectsDefault: { bezier: [0.34, 0.80, 0.34, 1.00, 1, 1], ms: 200 },
        effectsSlow:    { bezier: [0.34, 0.88, 0.34, 1.00, 1, 1], ms: 300 }
    })

    property real speed: 1.0
    property bool reduced: false

    function tok(name) { return tokens[name] || tokens.effectsDefault; }
    function isSpatial(name) { return String(name).indexOf("spatial") === 0; }
    function duration(name) {
        if (reduced && isSpatial(name)) return 0;
        return Math.round(tok(name).ms / Math.max(0.25, speed));
    }
    function curve(name) { return tok(name).bezier; }
    // Qt's SpringAnimation: stiffness grows with speed² (spring ≈ √k scaling → ×speed)
    function spring(name) { return reduced ? 60 : (tok(name).spring || 4.0) * speed; }
    function damping(name) { return reduced ? 1.0 : (tok(name).damping || 0.35); }

    FileView {
        path: Quickshell.env("HOME") + "/.config/hyprisland/settings.env"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const t = text();
            const s = new RegExp('^MOTION_SPEED="?([0-9.]+)"?', "m").exec(t);
            const r = new RegExp('^REDUCED_MOTION="?([01])"?', "m").exec(t);
            m.speed = s ? Math.min(3, Math.max(0.25, parseFloat(s[1]) || 1)) : 1;
            m.reduced = r ? r[1] === "1" : false;
        }
    }
}
