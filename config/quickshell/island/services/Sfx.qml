pragma Singleton
import QtQuick
import Quickshell
import qs.services

// ── Subtle UI sounds ──
// Short WAVs in ~/.config/hyprisland/sounds (made by tools/make-sounds.py), played through
// PipeWire as their own stream "hyprisland-sfx" (so the mixer can hide it and it never ducks music).
// SOUNDS=0 turns them off, SOUND_VOLUME=0..1 sets the level. Do Not Disturb keeps only timers.
Singleton {
    id: sfx
    readonly property string dir: Quickshell.env("HOME") + "/.config/hyprisland/sounds/"
    readonly property var known: ["launch", "notify", "toggle-on", "toggle-off", "screenshot", "timer", "error", "phone", "plug", "unplug", "volume"]
    property var last: ({})

    function play(name) {
        if (!Settings.sounds || known.indexOf(name) < 0) return;
        if (Notifs.dnd && name !== "timer") return;
        const now = Date.now();
        if (last[name] && now - last[name] < 70) return;     // key-repeat guard
        last[name] = now;
        Quickshell.execDetached(["pw-play", "--volume", String(Settings.soundVolume),
                                 "-P", "{ node.name = \"hyprisland-sfx\" media.role = \"Notification\" }",
                                 dir + name + ".wav"]);
    }
}
