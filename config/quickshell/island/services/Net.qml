pragma Singleton

import QtQuick
import Quickshell
import qs.services
import Quickshell.Networking

// Wi-Fi + Ethernet through NetworkManager (Quickshell.Networking).
Singleton {
    id: n

    readonly property var devices: Networking.devices.values
    readonly property var wifiDevice: devices.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wiredDevice: devices.find(d => d.type === DeviceType.Wired) || null

    readonly property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool wired: wiredDevice !== null && wiredDevice.connected
    readonly property var networks: wifiDevice ? wifiDevice.networks.values : []
    readonly property var active: networks.find(x => x.connected) || null
    readonly property bool connected: wired || active !== null
    readonly property string name: wired ? "Ethernet" : (active ? active.name : (wifiEnabled ? "Not connected" : "Wi-Fi off"))
    readonly property real strength: active ? active.signalStrength : 0

    // Sorted list for the panel: connected first, then known, then by signal
    readonly property var sorted: [...networks].filter(x => x.name !== "").sort((a, b) => {
        if (a.connected !== b.connected) return a.connected ? -1 : 1;
        if (a.known !== b.known) return a.known ? -1 : 1;
        return b.signalStrength - a.signalStrength;
    })

    readonly property int icon: {
        if (wired) return Theme.ic.ethernet;
        if (!wifiEnabled) return Theme.ic.wifiOff;
        if (!active) return Theme.ic.wifiOff;
        return Theme.wifiIcon(strength);
    }

    function setWifi(on) { Networking.wifiEnabled = on; }
    function scan(on) { if (wifiDevice) wifiDevice.scannerEnabled = on; }
    function secured(net) { return net.security !== WifiSecurityType.Open && net.security !== WifiSecurityType.Unknown; }
    function connectTo(net, psk) {
        if (!net) return;
        if (net.connected) { net.disconnect(); return; }
        if (psk && psk.length > 0) net.connectWithPsk(psk);
        else net.connect();
    }
}
