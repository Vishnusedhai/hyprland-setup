import QtQuick
import Quickshell
import qs.services
import qs.components

// Wi-Fi list: click to connect / disconnect; secured networks ask for a password.
PanelBase {
    id: np
    title: "Wi-Fi"
    showSwitch: Net.wifiDevice !== null
    switchOn: Net.wifiEnabled
    onSwitchToggled: Net.setWifi(!Net.wifiEnabled)

    property var asking: null          // network waiting for a password

    Component.onCompleted: Net.scan(true)
    Component.onDestruction: Net.scan(false)

    PanelRow {
        visible: Net.wired
        width: parent.width
        cp: Theme.ic.ethernet
        title: "Ethernet"
        subtitle: "Connected"
        active: true
    }

    Label {
        visible: Net.wifiDevice === null
        width: parent.width
        text: "No Wi-Fi adapter"
        color: Theme.fgSurfaceVariant
        horizontalAlignment: Text.AlignHCenter
        topPadding: 8
        bottomPadding: 8
    }
    Label {
        visible: Net.wifiDevice !== null && !Net.wifiEnabled
        width: parent.width
        text: "Wi-Fi is off"
        color: Theme.fgSurfaceVariant
        horizontalAlignment: Text.AlignHCenter
        topPadding: 8
        bottomPadding: 8
    }

    Flickable {
        visible: Net.wifiEnabled && Net.wifiDevice !== null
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
                model: Net.sorted
                delegate: Column {
                    id: entry
                    required property var modelData
                    width: list.width
                    spacing: 4
                    PanelRow {
                        width: parent.width
                        cp: Theme.wifiIcon(entry.modelData.signalStrength)
                        title: entry.modelData.name
                        subtitle: entry.modelData.connected ? "Connected"
                                : entry.modelData.stateChanging ? "Connecting…"
                                : entry.modelData.known ? "Saved" : (Net.secured(entry.modelData) ? "Secured" : "Open")
                        active: entry.modelData.connected
                        busy: entry.modelData.stateChanging
                        trailing: Net.secured(entry.modelData) ? Theme.ic.lock : 0
                        onClicked: {
                            const net = entry.modelData;
                            if (net.connected || net.known || !Net.secured(net)) Net.connectTo(net, "");
                            else np.asking = (np.asking === net ? null : net);
                        }
                    }
                    // Password box
                    Rectangle {
                        visible: np.asking === entry.modelData
                        width: parent.width
                        height: 44
                        radius: 14
                        color: Theme.surfaceContainerHighest
                        TextInput {
                            id: pass
                            anchors.fill: parent
                            anchors.leftMargin: 14
                            anchors.rightMargin: 50
                            verticalAlignment: TextInput.AlignVCenter
                            echoMode: TextInput.Password
                            color: Theme.fgSurface
                            font.family: Theme.font
                            font.pixelSize: 13
                            focus: visible
                            onAccepted: { Net.connectTo(entry.modelData, text); text = ""; np.asking = null; }
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                visible: pass.text === ""
                                text: "Password"
                                color: Theme.outline
                            }
                        }
                        IconButton {
                            anchors.right: parent.right
                            anchors.rightMargin: 4
                            anchors.verticalCenter: parent.verticalCenter
                            size: 36
                            cp: Theme.ic.check
                            checked: true
                            onClicked: { Net.connectTo(entry.modelData, pass.text); pass.text = ""; np.asking = null; }
                        }
                    }
                }
            }
        }
    }

    PanelRow {
        width: parent.width
        cp: Theme.ic.cog
        title: "Network settings"
        onClicked: { Shell.closeAll(); Shell.run(["nm-connection-editor"]); }
    }
}
