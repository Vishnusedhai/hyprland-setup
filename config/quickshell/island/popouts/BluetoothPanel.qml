import QtQuick
import Quickshell.Bluetooth
import qs.services
import qs.components

// Bluetooth devices: click to connect / disconnect / pair.
PanelBase {
    id: bp
    title: "Bluetooth"
    showSwitch: Bt.available
    switchOn: Bt.enabled
    onSwitchToggled: Bt.setEnabled(!Bt.enabled)

    Component.onCompleted: Bt.scan(true)
    Component.onDestruction: Bt.scan(false)

    Label {
        visible: !Bt.available || !Bt.enabled
        width: parent.width
        text: !Bt.available ? "No Bluetooth adapter" : "Bluetooth is off"
        color: Theme.fgSurfaceVariant
        horizontalAlignment: Text.AlignHCenter
        topPadding: 8
        bottomPadding: 8
    }

    Flickable {
        visible: Bt.enabled
        width: parent.width
        height: Math.min(contentHeight, 330)
        contentHeight: list.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Column {
            id: list
            width: parent.width
            spacing: 2
            Repeater {
                model: Bt.sorted
                delegate: PanelRow {
                    required property var modelData
                    width: list.width
                    cp: modelData.connected ? Theme.ic.btConnected : Theme.ic.bt
                    title: modelData.name
                    subtitle: modelData.connected ? ("Connected" + (modelData.batteryAvailable ? "  ·  " + Math.round(modelData.battery * 100) + "%" : ""))
                            : modelData.pairing ? "Pairing…"
                            : modelData.paired ? "Paired" : "Tap to pair"
                    active: modelData.connected
                    busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
                    onClicked: Bt.toggle(modelData)
                }
            }
            Label {
                visible: Bt.sorted.length === 0
                width: parent.width
                text: Bt.scanning ? "Searching…" : "No devices"
                color: Theme.fgSurfaceVariant
                horizontalAlignment: Text.AlignHCenter
                topPadding: 8
                bottomPadding: 8
            }
        }
    }

    PanelRow {
        width: parent.width
        cp: Theme.ic.cog
        title: "Bluetooth settings"
        onClicked: { Shell.closeAll(); Shell.run(["blueman-manager"]); }
    }
}
