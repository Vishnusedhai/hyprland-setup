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
    onChargingChanged: if (hasBattery) Shell.flash("charging", percent, charging)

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
