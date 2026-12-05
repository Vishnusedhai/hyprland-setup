pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// ── Downloads and file copies in progress (island live activity) ──
// Browsers don't publish download progress anywhere a Wayland shell can read, so this
// watches the Downloads folder for their partial files (*.part, *.crdownload …) and
// measures how fast they grow. Copies started with scripts/copy.sh (cpv / mvv) report a
// real percentage through ~/.cache/hyprisland/transfers/<pid>.json.
Singleton {
    id: tr

    readonly property string stateDir: Quickshell.env("HOME") + "/.cache/hyprisland/transfers"
    readonly property var partialRe: new RegExp("\\.(part|crdownload|download|opdownload)$")
    property string downloadsDir: ""
    property bool available: true

    property var downloads: ({})     // file name → { path, size, speed, at }
    property var copies: ({})        // pid file → { name, verb, pct, speed, eta }
    property string lastGone: ""     // partial file that was just renamed (a finished download)

    readonly property var items: {
        const out = [];
        for (const k in copies) {
            const c = copies[k];
            out.push({ key: k, kind: "copy", name: c.name, verb: c.verb || "Copying", pct: c.pct, detail: c.speed + (c.eta ? "  ·  " + c.eta + " left" : "") });
        }
        for (const k in downloads) {
            const d = downloads[k];
            out.push({ key: k, kind: "download", name: prettyName(k), verb: "Downloading", pct: -1, detail: bytes(d.size) + (d.speed > 0 ? "  ·  " + bytes(d.speed) + "/s" : "") });
        }
        return out;
    }
    readonly property bool active: items.length > 0
    readonly property var primary: items.length ? items[0] : null

    function prettyName(f) {
        const n = f.replace(partialRe, "");
        return /^Unconfirmed \d+$/.test(n) || /^\.com\.google\.Chrome\./.test(n) ? "File" : n;
    }
    function bytes(b) {
        if (!(b > 0)) return "0 B";
        const u = ["B", "KB", "MB", "GB", "TB"];
        let i = 0;
        while (b >= 1024 && i < u.length - 1) { b /= 1024; i++; }
        return (i >= 2 ? b.toFixed(1) : Math.round(b)) + " " + u[i];
    }

    // ── watch both folders ──
    Process {
        id: watcher
        running: true
        command: ["sh", "-c",
            'D=$(xdg-user-dir DOWNLOAD 2>/dev/null); [ -n "$D" ] && [ "$D" != "$HOME" ] || D="$HOME/Downloads"; ' +
            'mkdir -p "$D" "$1"; echo "DIR|$D"; ' +
            'for f in "$D"/*.part "$D"/*.crdownload "$D"/*.download "$D"/*.opdownload "$1"/*.json; do [ -e "$f" ] && echo "${f%/*}/|CREATE|${f##*/}"; done; ' +
            'command -v inotifywait >/dev/null || { echo "NOINOTIFY|"; exit 0; }; ' +
            'exec inotifywait -m -q -e create,moved_to,moved_from,delete --format "%w|%e|%f" "$D" "$1"',
            "sh", tr.stateDir]
        stdout: SplitParser { onRead: line => tr.event(line) }
        onExited: code => { if (tr.available) restart.restart(); }
    }
    Timer { id: restart; interval: 5000; onTriggered: watcher.running = true }

    function event(line) {
        const p = line.split("|");
        if (p[0] === "DIR") { downloadsDir = p[1]; return; }
        if (p[0] === "NOINOTIFY") { available = false; return; }
        if (p.length < 3) return;
        const dir = p[0], ev = p[1], f = p.slice(2).join("|");
        const isState = dir.replace(/\/$/, "") === stateDir;
        if (isState) {
            if (!/\.json$/.test(f)) return;
            if (/CREATE|MOVED_TO/.test(ev)) readCopy(f);
            else if (/DELETE|MOVED_FROM/.test(ev)) { const c = Object.assign({}, copies); delete c[f]; copies = c; }
            return;
        }
        if (partialRe.test(f)) {
            if (/CREATE|MOVED_TO/.test(ev)) {
                const d = Object.assign({}, downloads);
                d[f] = { path: dir + f, size: 0, speed: 0, at: Date.now() };
                downloads = d;
            } else if (/DELETE|MOVED_FROM/.test(ev)) {
                const d = Object.assign({}, downloads); delete d[f]; downloads = d;
                // renamed away = finished (the final name follows as MOVED_TO); deleted = cancelled
                if (/MOVED_FROM/.test(ev)) { lastGone = f; goneTimer.restart(); }
            }
        } else if (/MOVED_TO/.test(ev) && lastGone !== "") {
            goneTimer.stop();
            lastGone = "";
            finished(f);
        }
    }
    Timer { id: goneTimer; interval: 800; onTriggered: { if (tr.lastGone) tr.finished(tr.prettyName(tr.lastGone)); tr.lastGone = ""; } }
    function finished(name) {
        if (/^\./.test(name)) return;           // temp files some apps shuffle around
        Shell.toast(Theme.ic.download, "Downloaded", name, "ok");
        Sfx.play("toggle-on");
    }

    // copy.sh progress files
    property var readQueue: []
    function readCopy(f) { if (readQueue.indexOf(f) < 0) readQueue = readQueue.concat([f]); pump(); }
    function pump() {
        if (copyReader.running || !readQueue.length) return;
        copyReader.file = readQueue[0];
        readQueue = readQueue.slice(1);
        copyReader.command = ["cat", stateDir + "/" + copyReader.file];
        copyReader.running = true;
    }
    Process {
        id: copyReader
        property string file: ""
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(this.text);
                    const c = Object.assign({}, tr.copies);
                    c[copyReader.file] = j;
                    tr.copies = c;
                } catch (e) {}
            }
        }
        onExited: tr.pump()
    }

    // download sizes, once a second while something downloads
    Timer {
        interval: 1000
        repeat: true
        running: Object.keys(tr.downloads).length > 0
        onTriggered: if (!sizer.running) {
            sizer.command = ["stat", "-c", "%s|%n", "--"].concat(Object.keys(tr.downloads).map(k => tr.downloads[k].path));
            sizer.running = true;
        }
    }
    Process {
        id: sizer
        stdout: StdioCollector {
            onStreamFinished: {
                const d = Object.assign({}, tr.downloads), now = Date.now();
                for (const line of this.text.split("\n")) {
                    const i = line.indexOf("|");
                    if (i < 0) continue;
                    const size = parseInt(line.slice(0, i)), name = line.slice(i + 1).split("/").pop();
                    const o = d[name];
                    if (!o) continue;
                    const dt = Math.max(0.2, (now - o.at) / 1000);
                    const inst = Math.max(0, (size - o.size) / dt);
                    d[name] = { path: o.path, size: size, speed: o.speed > 0 ? o.speed * 0.6 + inst * 0.4 : inst, at: now };
                }
                tr.downloads = d;
            }
        }
    }
}
