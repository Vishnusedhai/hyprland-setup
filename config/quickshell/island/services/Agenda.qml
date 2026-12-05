pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// ── Upcoming events (khal; synced by vdirsyncer if set up) via scripts/agenda.sh ──
Singleton {
    id: ag
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/agenda.sh"
    property bool available: false
    property var events: []
    property int syncCount: 0

    // next few events, today's first; past timed events of today are dropped
    readonly property var upcoming: {
        const now = new Date(), today = Qt.formatDate(now, "yyyy-MM-dd"), hm = Qt.formatTime(now, "HH:mm");
        return events.filter(e => e.date > today || (e.date === today && (e.allDay || !e.end || e.end >= hm))).slice(0, 4);
    }
    function when(e) {
        const today = new Date(), d = new Date(e.date + "T12:00:00");
        const diff = Math.round((new Date(d.getFullYear(), d.getMonth(), d.getDate()) - new Date(today.getFullYear(), today.getMonth(), today.getDate())) / 86400000);
        const day = diff === 0 ? "Today" : diff === 1 ? "Tomorrow" : Qt.formatDate(d, "ddd d MMM");
        return day + (e.allDay || !e.time ? "" : "  ·  " + e.time + (e.end ? "–" + e.end : ""));
    }

    function refresh(sync) {
        if (proc.running) return;
        proc.command = sync ? [script, "--sync"] : [script];
        proc.running = true;
    }
    Process {
        id: proc
        stdout: StdioCollector {
            onStreamFinished: {
                try { const j = JSON.parse(this.text); ag.available = !!j.available; ag.events = j.events || []; }
                catch (e) {}
            }
        }
    }
    // read local calendars every 5 min, sync with the server every 15
    Timer {
        interval: 5 * 60000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { ag.refresh(ag.syncCount % 3 === 0); ag.syncCount++; }
    }
}
