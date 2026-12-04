pragma Singleton

import QtQuick
import Quickshell
import qs.services
import Quickshell.Io

// CPU, memory, temperature, disk and uptime for the island's System page.
Singleton {
    id: sys

    property bool active: false          // only poll while someone is looking
    property real cpu: 0
    property real mem: 0
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real temp: 0
    property real disk: 0
    property string diskText: ""
    property string uptime: ""

    property var lastCpu: null

    // One small process per tick reads /proc (FileView can't size procfs files)
    Process {
        id: procRead
        command: ["sh", "-c", "head -n1 /proc/stat; echo ---; cat /proc/meminfo; echo ---; cat /proc/uptime"]
        stdout: StdioCollector { onStreamFinished: sys.parse(this.text) }
    }

    Process {
        id: tempProc
        command: ["sh", "-c", "for z in /sys/class/thermal/thermal_zone*; do t=$(cat $z/type 2>/dev/null); case $t in x86_pkg_temp|k10temp|Tctl|cpu*|acpitz) cat $z/temp; exit;; esac; done; cat /sys/class/hwmon/hwmon*/temp1_input 2>/dev/null | head -n1"]
        stdout: StdioCollector { onStreamFinished: { const v = parseInt(this.text); if (!isNaN(v)) sys.temp = v / 1000; } }
    }
    Process {
        id: diskProc
        command: ["sh", "-c", "df -h --output=pcent,used,size / | tail -n1"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split(/\s+/);
                if (parts.length >= 3) {
                    sys.disk = parseInt(parts[0]) / 100;
                    sys.diskText = parts[1] + " / " + parts[2];
                }
            }
        }
    }

    function poll() {
        procRead.running = true;
        tempProc.running = true;
    }

    function parse(txt) {
        const parts = txt.split("---\n");
        if (parts.length < 3) return;
        // CPU
        const f = parts[0].trim().split(/\s+/).slice(1).map(Number);
        if (f.length >= 4) {
            const idle = f[3] + (f[4] || 0);
            const total = f.reduce((x, y) => x + y, 0);
            if (lastCpu) {
                const dt = total - lastCpu.total, di = idle - lastCpu.idle;
                if (dt > 0) cpu = Math.max(0, Math.min(1, 1 - di / dt));
            }
            lastCpu = { total: total, idle: idle };
        }
        // Memory
        const mi = {};
        parts[1].split("\n").forEach(l => { const m = l.match(/^(\w+):\s+(\d+)/); if (m) mi[m[1]] = parseInt(m[2]); });
        if (mi.MemTotal) {
            memTotalGb = mi.MemTotal / 1048576;
            memUsedGb = (mi.MemTotal - (mi.MemAvailable || 0)) / 1048576;
            mem = memUsedGb / memTotalGb;
        }
        // Uptime
        const secs = parseFloat(parts[2]);
        if (!isNaN(secs)) {
            const d = Math.floor(secs / 86400), h = Math.floor((secs % 86400) / 3600), m = Math.floor((secs % 3600) / 60);
            uptime = (d > 0 ? d + "d " : "") + (h > 0 ? h + "h " : "") + m + "m";
        }
    }

    Timer { interval: 2000; repeat: true; running: sys.active; triggeredOnStart: true; onTriggered: sys.poll() }
    Timer { interval: 30000; repeat: true; running: sys.active; triggeredOnStart: true; onTriggered: diskProc.running = true }
}
