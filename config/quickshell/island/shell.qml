//@ pragma UseQApplication
// ╭──────────────────────────────────────────────────────────────╮
// │  hyprisland shell: bar + dynamic island + panels + wallpapers  │
// │  Run:   qs -c island            (autostarted by Hyprland)      │
// │  Debug: pkill qs; qs -c island  → errors print in the terminal │
// │  IPC:   qs -c island ipc show                                  │
// ╰──────────────────────────────────────────────────────────────╯
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.services
import qs.bar
import qs.island
import qs.popouts
import qs.roller

ShellRoot {
    id: root

    // Keep track of the focused monitor (popups appear there)
    Binding {
        target: Shell
        property: "focusedScreen"
        value: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    }

    // Workspace switch → tiny island activity
    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            const w = Hyprland.focusedWorkspace;
            if (w && w.id > 0) Shell.flash("workspace", 0, false, w.name);
        }
    }

    Variants {
        model: Quickshell.screens
        delegate: Component { Bar {} }
    }
    Variants {
        model: Quickshell.screens
        delegate: Component { Popouts {} }
    }
    Variants {
        model: Quickshell.screens
        delegate: Component { Island {} }
    }
    Variants {
        model: Quickshell.screens
        delegate: Component { WallRoller {} }
    }

    // Spotlight search, overview and Alt+Tab: one window each, opened on the focused monitor
    // Loaded separately, so a problem in one of them can never take the bar and island down
    LazyLoader { active: true; source: "launcher/Launcher.qml" }
    LazyLoader { active: true; source: "overview/Overview.qml" }
    LazyLoader { active: true; source: "overview/Switcher.qml" }

    // clock-driven things (light/dark by the sun, wallpaper rotation) start with the shell
    Component.onCompleted: { Schedule.loaded; Timers.loaded; }

    // ── IPC: keybinds and scripts talk to the shell through these ──
    IpcHandler {
        target: "island"

        function toggleCenter(): void { Shell.toggleExpanded("home", Shell.focusedScreen); }
        function openCenter(): void { Shell.expand("home", Shell.focusedScreen); }
        function closeCenter(): void { Shell.closeAll(); }
        function notifications(): void { Shell.toggleExpanded("notifications", Shell.focusedScreen); }
        function system(): void { Shell.toggleExpanded("system", Shell.focusedScreen); }
        function toggleDnd(): void { Notifs.dnd = !Notifs.dnd; }
        function clearAll(): void { Notifs.clearAll(); }
        function wallpapers(): void { Shell.toggleRoller("walls"); }
        function themes(): void { Shell.toggleRoller("themes"); }
        function fonts(): void { Shell.toggleRoller("fonts"); }
        function closeWallpapers(): void { Shell.rollerOpen = false; }
        function popout(name: string): void { Shell.togglePopout(name, Shell.focusedScreen, 99999); }
        function brightness(percent: int): void { Power.showBrightness(percent); }
        function kbdLight(level: int, max: int): void { Power.showKbd(level, max); }
        function mic(muted: bool): void { Shell.flash("mic", muted ? 0 : 1, muted); }
        function setRecording(on: bool): void { Toggles.recording = on; }
        function setGamemode(on: bool): void { Toggles.game = on; }
        // search: launcher("") apps · launcher(";") clipboard · launcher(":") emoji · launcher("=") calc …
        function launcher(prefix: string): void { Shell.toggleLauncher(prefix); }
        function overview(): void { Shell.toggleOverview(); }
        function timer(duration: string): void { if (!Timers.startText(duration)) Shell.toast(Theme.ic.timerOutline, "Timer", "Try 10m, 1h30m or 1:30", "error"); }
        function pomodoro(): void { Timers.startPomodoro(); }
        function stopwatch(): void { Timers.startStopwatch(); }
        function cancelTimers(): void { Timers.cancelAll(); }
        function sound(name: string): void { Sfx.play(name); }
        function ping(): string { return "pong"; }
        function status(): string {
            const n = Notifs.count;
            const cls = Notifs.dnd ? "dnd" : (n > 0 ? "has" : "none");
            return JSON.stringify({ text: n > 0 ? String(n) : "", alt: cls, class: cls, tooltip: n + " notifications" });
        }
    }
}
