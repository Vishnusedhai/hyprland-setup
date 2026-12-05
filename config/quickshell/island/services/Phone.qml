pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

// ── Your Android phone, through KDE Connect ──
// Battery and name come from scripts/phone.sh (busctl → JSON) every 30 s.
// Phone notifications arrive as normal notifications (see Notifs.fromPhone);
// incoming calls become an island activity (call / callStarted).
Singleton {
    id: ph
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/phone.sh"

    property bool available: false
    property bool running: false
    property var devices: []
    readonly property var device: {
        for (const d of devices) if (d.reachable) return d;
        return null;
    }
    readonly property bool connected: device !== null
    readonly property string name: device ? device.name : ""
    readonly property int charge: device ? device.charge : -1
    readonly property bool charging: device ? device.charging : false

    function refresh() { if (!poll.running) poll.running = true; }
    Process {
        id: poll
        command: [ph.script, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(this.text);
                    ph.available = !!j.available;
                    ph.running = !!j.running;
                    ph.devices = j.devices || [];
                } catch (e) { ph.available = false; ph.devices = []; }
            }
        }
    }
    Timer { interval: 30000; running: true; repeat: true; triggeredOnStart: true; onTriggered: ph.refresh() }

    function act(args) { Quickshell.execDetached([script].concat(args)); refreshSoon.restart(); }
    Timer { id: refreshSoon; interval: 4000; onTriggered: ph.refresh() }
    function ring() { act(["ring"]); }
    function ping() { act(["ping"]); }
    function sendClipboard() { act(["clipboard"]); }
    function pickAndShare() { act(["share"]); }
    function share(paths) { act(["share"].concat(paths)); }
    function pair() { act(["pair"]); }

    // ── incoming call (KDE Connect telephony notification) ──
    property var call: null
    readonly property string caller: call ? (call.body || call.summary || "Unknown") : ""
    property real callAt: 0
    function callStarted(n) {
        call = n;
        callAt = Date.now();
        Sfx.play("phone");
    }
    function mute() {
        if (!call || !call.actions) return;
        for (let i = 0; i < call.actions.length; i++) {
            const a = call.actions[i];
            if (/mute/i.test(a.text || "") || /mute/i.test(a.identifier || "")) { a.invoke(); break; }
        }
        endCall();
    }
    function endCall() {
        if (call) { try { call.dismiss(); } catch (e) {} }
        call = null;
    }
    Connections {
        target: ph.call
        ignoreUnknownSignals: true
        function onClosed(reason) { ph.call = null; }
    }
    // calls stop ringing on their own; never keep a stale pill
    Timer { interval: 5000; running: ph.call !== null; repeat: true; onTriggered: if (Date.now() - ph.callAt > 90000) ph.call = null }
}
