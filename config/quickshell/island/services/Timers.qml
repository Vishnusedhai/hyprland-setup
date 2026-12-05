pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "timefmt.js" as TF

// ── Timers, stopwatch and Pomodoro ──
// Saved as absolute end times in ~/.local/state/hyprisland/timers.json, so they keep
// counting through a shell restart (and finish right away if they ended meanwhile).
//   timer:     { id, kind:"timer", label, end, total, paused, left }
//   stopwatch: { id, kind:"stopwatch", label, start, paused, elapsed }
//   pomodoro:  { …timer fields…, kind:"pomodoro", phase:"focus"|"break", round }
Singleton {
    id: tm

    property var list: []
    property real now: Date.now()
    readonly property bool active: list.length > 0
    readonly property bool ticking: list.some(t => !t.paused)

    // the one the island shows: the next timer to finish, else a stopwatch
    readonly property var primary: {
        let best = null;
        for (const t of list) {
            if (t.kind === "stopwatch") { if (!best) best = t; continue; }
            if (!best || best.kind === "stopwatch" || left(t) < left(best)) best = t;
        }
        return best;
    }

    function left(t) { return t.kind === "stopwatch" ? 0 : t.paused ? t.left : Math.max(0, (t.end - now) / 1000); }
    function elapsed(t) { return t.paused ? t.elapsed : t.elapsed + (now - t.start) / 1000; }
    function progress(t) {           // 0 → 1
        if (!t || t.kind === "stopwatch") return 0;
        return t.total > 0 ? Math.min(1, 1 - left(t) / t.total) : 1;
    }
    function text(t) { return !t ? "" : t.kind === "stopwatch" ? TF.clock(elapsed(t)) : TF.clock(Math.ceil(left(t))); }

    function uid() { return Date.now().toString(36) + Math.floor(Math.random() * 1e4).toString(36); }
    function put(t) { list = list.concat([t]); save(); now = Date.now(); }
    function replace(id, f) { list = list.map(t => t.id === id ? f(Object.assign({}, t)) : t); save(); }

    function startTimer(seconds, label) {
        const s = Math.max(1, Math.round(seconds));
        put({ id: uid(), kind: "timer", label: label || TF.human(s) + " timer", end: Date.now() + s * 1000, total: s, paused: false, left: s });
        Sfx.play("toggle-on");
    }
    function startStopwatch() {
        put({ id: uid(), kind: "stopwatch", label: "Stopwatch", start: Date.now(), paused: false, elapsed: 0 });
        Sfx.play("toggle-on");
    }
    function startPomodoro() {
        const s = Settings.pomodoroMinutes * 60;
        list = list.filter(t => t.kind !== "pomodoro");
        put({ id: uid(), kind: "pomodoro", label: "Focus", phase: "focus", round: 1, end: Date.now() + s * 1000, total: s, paused: false, left: s });
        Sfx.play("toggle-on");
    }
    // a typed duration ("10m", "1:30", "25") → timer; false when it can't parse
    function startText(s, label) {
        const sec = TF.parseDuration(s);
        if (sec <= 0) return false;
        startTimer(sec, label);
        return true;
    }

    function pause(id) {
        replace(id, t => {
            if (t.paused) return t;
            if (t.kind === "stopwatch") t.elapsed = elapsed(t); else t.left = left(t);
            t.paused = true;
            return t;
        });
    }
    function resume(id) {
        replace(id, t => {
            if (!t.paused) return t;
            if (t.kind === "stopwatch") t.start = Date.now(); else t.end = Date.now() + t.left * 1000;
            t.paused = false;
            return t;
        });
    }
    function toggle(id) { const t = list.find(x => x.id === id); if (t) { if (t.paused) resume(id); else pause(id); } }
    function cancel(id) { list = list.filter(t => t.id !== id); save(); }
    function cancelAll() { list = []; save(); }
    function addMinute(id) { replace(id, t => { if (t.paused) t.left += 60; else t.end += 60000; t.total += 60; return t; }); }

    function finish(t) {
        Sfx.play("timer");
        if (t.kind === "pomodoro") {
            const focus = t.phase === "focus";
            const next = (focus ? Settings.breakMinutes : Settings.pomodoroMinutes) * 60;
            Quickshell.execDetached(["notify-send", "-a", "Timer", "-i", "alarm-symbolic", "-u", "critical",
                                     focus ? "Focus done — take a break" : "Break over — back to it",
                                     focus ? "Round " + t.round + " finished. " + TF.human(next) + " break." : "Round " + (t.round + 1) + " starts now."]);
            replace(t.id, x => {
                x.phase = focus ? "break" : "focus";
                x.label = focus ? "Break" : "Focus";
                if (!focus) x.round += 1;
                x.total = next; x.left = next; x.end = Date.now() + next * 1000;
                return x;
            });
            return;
        }
        Quickshell.execDetached(["notify-send", "-a", "Timer", "-i", "alarm-symbolic", "-u", "critical", "Time's up", t.label]);
        cancel(t.id);
    }

    Timer {
        interval: 250
        repeat: true
        running: tm.ticking
        onTriggered: {
            tm.now = Date.now();
            for (const t of tm.list)
                if (t.kind !== "stopwatch" && !t.paused && t.end <= tm.now) { tm.finish(t); break; }
        }
    }

    // ── persistence ──
    property bool loaded: false
    function save() { if (loaded) store.setText(JSON.stringify(list)); }
    FileView {
        id: store
        path: Quickshell.env("HOME") + "/.local/state/hyprisland/timers.json"
        printErrors: false
        atomicWrites: true
        onLoaded: {
            try { const v = JSON.parse(text()); tm.list = Array.isArray(v) ? v.filter(t => t && t.id && t.kind) : []; }
            catch (e) { tm.list = []; }
            tm.loaded = true;
            tm.now = Date.now();
        }
        onLoadFailed: tm.loaded = true
    }
}
