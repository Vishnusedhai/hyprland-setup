pragma Singleton

import QtQuick
import Quickshell
import qs.services
import Quickshell.Io
import Quickshell.Services.UPower

// Battery (UPower) + screen brightness (brightnessctl).
Singleton {
    id: p

    readonly property var dev: UPower.displayDevice
    readonly property bool hasBattery: dev !== null && dev.isLaptopBattery && dev.isPresent
    readonly property real percent: dev ? dev.percentage : 0
    readonly property bool charging: dev !== null && (dev.state === UPowerDeviceState.Charging || dev.state === UPowerDeviceState.FullyCharged || dev.state === UPowerDeviceState.PendingCharge)
    readonly property string timeLeft: {
        if (!dev) return "";
        const s = charging ? dev.timeToFull : dev.timeToEmpty;
        if (!s || s <= 0) return charging ? "Charging" : "";
        const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60);
        return (h > 0 ? h + "h " : "") + m + "m " + (charging ? "until full" : "left");
    }
    onChargingChanged: if (hasBattery) { Shell.flash("charging", percent, charging); if (Shell.armed) Sfx.play(charging ? "plug" : "unplug"); }

    // ── Brightness ──
    property bool hasBacklight: false
    property real brightness: 0.5
    property int pending: -1

    Process {
        id: probe
        running: true
        command: ["sh", "-c", "ls /sys/class/backlight/ 2>/dev/null | head -n1 | grep -q . && brightnessctl -m 2>/dev/null | cut -d, -f4 | tr -d '%'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = parseInt(this.text.trim());
                p.hasBacklight = !isNaN(v);
                if (!isNaN(v)) p.brightness = v / 100;
            }
        }
    }
    Timer { interval: 15000; repeat: true; running: p.hasBacklight; onTriggered: probe.running = true }

    // ── Keyboard backlight (laptops) ──
    readonly property string kbdScript: Quickshell.env("HOME") + "/.config/hypr/scripts/kbd-light.sh"
    property bool hasKbd: false
    property string kbdDev: ""
    property int kbdLevel: 0
    property int kbdMax: 1
    readonly property real kbdValue: kbdMax > 0 ? kbdLevel / kbdMax : 0
    property int kbdPending: -1
    Process {
        id: kbdProbe
        running: true
        command: ["sh", "-c", "\"$0\" device && \"$0\"", p.kbdScript]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = this.text.trim().split("\n");
                if (lines.length < 2) { p.hasKbd = false; return; }
                const v = lines[1].trim().split(" ").map(x => parseInt(x));
                if (v.length !== 2 || isNaN(v[0]) || isNaN(v[1]) || v[1] <= 0) { p.hasKbd = false; return; }
                p.kbdDev = lines[0].trim();
                if (p.kbdPending < 0) p.kbdLevel = v[0];
                p.kbdMax = v[1];
                p.hasKbd = true;
            }
        }
    }
    // firmware Fn keys change the light without telling us: check now and then
    Timer { interval: 20000; repeat: true; running: p.hasKbd; onTriggered: kbdProbe.running = true }

    function setKbd(v) {                          // v: 0..1 from the slider, snapped to real levels
        if (!hasKbd) return;
        kbdLevel = Math.max(0, Math.min(kbdMax, Math.round(v * kbdMax)));
        kbdPending = kbdLevel;
        if (!kbdThrottle.running) kbdThrottle.start();
    }
    function toggleKbd() {
        if (!hasKbd) return;
        Quickshell.execDetached([kbdScript, "toggle"]);
        kbdRefresh.restart();
    }
    function showKbd(level, max) {                // from kbd-light.sh through IPC (Fn keys)
        kbdLevel = level; kbdMax = Math.max(1, max); hasKbd = true;
        Shell.flash("kbd", kbdValue, level === 0);
    }
    Timer {
        id: kbdThrottle
        interval: 80
        onTriggered: {
            if (p.kbdPending >= 0 && p.kbdDev !== "")
                Quickshell.execDetached(["brightnessctl", "-q", "-d", p.kbdDev, "set", String(p.kbdPending)]);
            p.kbdPending = -1;
        }
    }
    Timer { id: kbdRefresh; interval: 400; onTriggered: kbdProbe.running = true }

    function setBrightness(v) {
        brightness = Math.max(0.01, Math.min(1, v));
        pending = Math.round(brightness * 100);
        if (!throttle.running) throttle.start();
    }
    function showBrightness(percentValue) {
        brightness = percentValue / 100;
        Shell.flash("brightness", brightness, false);
    }
    Timer {
        id: throttle
        interval: 60
        onTriggered: {
            if (p.pending > 0) Quickshell.execDetached(["brightnessctl", "-q", "set", p.pending + "%"]);
            p.pending = -1;
        }
    }
}
