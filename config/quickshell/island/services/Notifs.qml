pragma Singleton

import QtQuick
import Quickshell
import qs.services
import Quickshell.Services.Notifications

// Notification daemon: every app notification lands here.
// New ones pop out of the island one at a time; all stay in the list until dismissed.
Singleton {
    id: store

    property bool dnd: false
    property int unread: 0
    property var current: null
    property var queue: []
    property bool paused: false
    property var times: ({})
    property real now: Date.now()

    readonly property var list: {
        const v = server.trackedNotifications.values;
        const out = [];
        for (let i = v.length - 1; i >= 0; i--) out.push(v[i]);
        return out;
    }
    readonly property int count: list.length

    Timer { interval: 30000; running: true; repeat: true; onTriggered: store.now = Date.now() }

    function ago(n) {
        if (!n) return "";
        const t = times[n.id];
        if (!t) return "now";
        const sec = Math.max(0, Math.floor((now - t) / 1000));
        if (sec < 60) return "now";
        const m = Math.floor(sec / 60);
        if (m < 60) return m + "m";
        const h = Math.floor(m / 60);
        return h < 24 ? h + "h" : Math.floor(h / 24) + "d";
    }

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: true
        persistenceSupported: true
        // KDE Connect then sends the phone app's clean title/body and its name in this hint
        extraHints: ["x-kde-display-appname"]

        onNotification: n => {
            // Our own status messages become a small island toast, not a card in the list
            if (n.appName === "hyprisland") {
                const h = n.hints || {};
                const tone = n.urgency === NotificationUrgency.Critical ? "error" : (h["x-hyprisland-tone"] || "normal");
                Shell.toast(Theme.iconFor(h["x-hyprisland-icon"] || n.appIcon) || Theme.ic.info, n.summary, n.body, tone);
                return;
            }
            // Incoming phone call (KDE Connect telephony): its own island activity
            if (store.isCall(n)) {
                n.tracked = true;
                Phone.callStarted(n);
                return;
            }
            n.tracked = true;
            store.times[n.id] = Date.now();
            store.now = Date.now();
            store.unread++;
            if (store.dnd && n.urgency !== NotificationUrgency.Critical) return;
            // screenshots and timers make their own sound
            if (n.appName !== "Screenshot" && n.appName !== "Timer") Sfx.play(store.fromPhone(n) ? "phone" : "notify");
            if (store.current === null) store.show(n);
            else store.queue = store.queue.concat([n]);
        }
    }

    // ── Phone (KDE Connect) helpers ──
    function hint(n, k) { return n && n.hints ? n.hints[k] : undefined; }
    function fromPhone(n) { return !!hint(n, "x-kdeconnect-source-device"); }
    function phoneName(n) { return hint(n, "x-kde-origin-name") || hint(n, "x-kdeconnect-source-device") || ""; }
    // the app's name as people know it ("WhatsApp" rather than "KDE Connect")
    function displayApp(n) { return (n && (hint(n, "x-kde-display-appname") || n.appName)) || ""; }
    function isCall(n) {
        if (!n || !n.actions) return false;
        const who = (n.appName || "") + " " + (n.desktopEntry || "");
        if (!/kde ?connect/i.test(who)) return false;
        for (let i = 0; i < n.actions.length; i++)
            if (/mute/i.test(n.actions[i].text || "") || /mute/i.test(n.actions[i].identifier || "")) return true;
        return false;
    }

    function show(n) {
        current = n;
        popTimer.interval = n.urgency === NotificationUrgency.Critical ? 10000
                          : (n.actions && n.actions.length > 0) ? 7500 : 5000;
        if (!paused) popTimer.restart();
    }
    function next() {
        popTimer.stop();
        while (queue.length > 0) {
            const n = queue[0];
            queue = queue.slice(1);
            if (n && n.tracked) { show(n); return; }
        }
        current = null;
    }
    function dismiss(n) { if (n) n.dismiss(); }
    function invokeDefault(n) {
        if (!n || !n.actions) return;
        for (let i = 0; i < n.actions.length; i++)
            if (n.actions[i].identifier === "default") { n.actions[i].invoke(); return; }
    }
    function clearAll() {
        popTimer.stop();
        queue = [];
        current = null;
        const v = [...server.trackedNotifications.values];
        for (let i = 0; i < v.length; i++) v[i].dismiss();
    }

    onPausedChanged: {
        if (current === null) return;
        if (paused) popTimer.stop(); else popTimer.restart();
    }

    Timer { id: popTimer; onTriggered: store.next() }

    Connections {
        target: store.current
        ignoreUnknownSignals: true
        function onClosed(reason) { store.next(); }
    }
}
