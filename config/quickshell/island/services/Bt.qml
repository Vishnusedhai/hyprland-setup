pragma Singleton

import QtQuick
import Quickshell
import qs.services
import Quickshell.Bluetooth

// Bluetooth through BlueZ (Quickshell.Bluetooth).
Singleton {
    id: b

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool available: adapter !== null
    readonly property bool enabled: adapter !== null && adapter.enabled
    readonly property bool scanning: adapter !== null && adapter.discovering
    readonly property var devices: adapter ? adapter.devices.values : []
    readonly property var connected: devices.filter(d => d.connected)
    readonly property string label: !enabled ? "Off" : connected.length === 1 ? connected[0].name
                                  : connected.length > 1 ? connected.length + " devices" : "On"

    readonly property var sorted: [...devices].filter(d => d.name !== "").sort((x, y) => {
        if (x.connected !== y.connected) return x.connected ? -1 : 1;
        if (x.paired !== y.paired) return x.paired ? -1 : 1;
        return x.name.localeCompare(y.name);
    })

    function setEnabled(on) { if (adapter) adapter.enabled = on; }
    function scan(on) { if (adapter && adapter.enabled) adapter.discovering = on; }
    function toggle(dev) {
        if (!dev) return;
        if (dev.connected) dev.disconnect();
        else if (!dev.paired) dev.pair();
        else dev.connect();
    }
}
