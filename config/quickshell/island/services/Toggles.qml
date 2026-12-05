pragma Singleton

import QtQuick
import Quickshell
import qs.services
import Quickshell.Io

// Night light, game mode, dark theme, recording, caffeine.
Singleton {
    id: t

    property bool night: false
    property bool game: false
    property bool dark: true
    property bool caffeine: false        // handled by IdleInhibitor in the bar
    property bool recording: false
    property real recStart: 0

    onRecordingChanged: recStart = recording ? Date.now() : 0

    function refresh() { if (!statusProc.running) statusProc.running = true; }

    Process {
        id: statusProc
        command: [Shell.scripts + "qs-status.sh"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const s = JSON.parse(this.text);
                    t.night = !!s.night;
                    t.game = !!s.game;
                    t.dark = !!s.dark;
                } catch (e) {}
            }
        }
    }
    Timer { interval: 1500; running: true; onTriggered: t.refresh() }
    Timer { id: later; interval: 900; onTriggered: t.refresh() }
    Timer { interval: 5000; repeat: true; running: Shell.expanded; onTriggered: t.refresh() }

    // Recording state is mirrored from a file written by record.sh
    FileView {
        path: Quickshell.env("HOME") + "/.cache/hyprisland/recording"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: t.recording = text().trim() === "1"
    }

    function toggle(id) {
        if (["night", "game", "dark", "caffeine"].indexOf(id) >= 0) Sfx.play(toggleState(id) ? "toggle-off" : "toggle-on");
        switch (id) {
        case "night": night = !night; Shell.script("nightlight.sh"); break;
        case "game": game = !game; Shell.script("gamemode.sh"); break;
        case "dark": dark = !dark; Shell.script("theme.sh", ["toggle-mode"]); break;
        case "caffeine": caffeine = !caffeine; return;
        case "record": Shell.closeAll(); Shell.script("record.sh", ["screen"]); return;
        case "screenshot": Shell.closeAll(); Shell.script("screenshot.sh", ["area"]); return;
        }
        later.restart();
    }
    function toggleState(id) { return id === "night" ? night : id === "game" ? game : id === "dark" ? dark : id === "caffeine" ? caffeine : false; }
}
