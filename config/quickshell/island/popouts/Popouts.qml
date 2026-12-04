import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// One full-screen layer per monitor. While a panel (or the expanded island) is open
// it catches clicks outside so they close it; Esc closes too.
PanelWindow {
    id: pop
    required property var modelData
    screen: modelData
    readonly property string screenName: modelData ? modelData.name : ""

    readonly property bool panelOpen: Shell.popout !== "" && Shell.popoutScreen === screenName
    readonly property bool islandOpen: Shell.expanded && Shell.expandedScreen === screenName
    readonly property bool open: panelOpen || islandOpen

    property bool mapped: false
    onOpenChanged: {
        if (open) { unmap.stop(); mapped = true; focusTimer.restart(); }
        else unmap.restart();
    }
    Timer { id: unmap; interval: 300; onTriggered: pop.mapped = false }
    Timer { id: focusTimer; interval: 50; onTriggered: keys.forceActiveFocus() }

    visible: mapped
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Top
    WlrLayershell.namespace: "hyprisland-popouts"
    WlrLayershell.keyboardFocus: open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"

    Item {
        id: keys
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: Shell.closeAll()
    }

    // Click outside = close
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.AllButtons
        onClicked: Shell.closeAll()
    }

    // ── The panel ──
    Rectangle {
        id: panel
        readonly property real w: 360
        width: w
        height: loader.item ? loader.item.implicitHeight + 32 : 0
        x: Math.max(10, Math.min(pop.width - w - 10, Shell.popoutX - w / 2))
        y: Theme.barMargin + Theme.barHeight + 8 + (pop.panelOpen ? 0 : -12)
        radius: 22
        color: Theme.glassPanel
        border.width: 1
        border.color: Theme.glassEdge
        opacity: pop.panelOpen ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on y { SpringAnimation { spring: 4; damping: 0.5 } }
        Behavior on height { SpringAnimation { spring: 4; damping: 0.5 } }
        Behavior on x { enabled: pop.panelOpen; SpringAnimation { spring: 4; damping: 0.5 } }
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#90000000"; shadowBlur: 0.9; shadowVerticalOffset: 4 }

        MouseArea { anchors.fill: parent }   // clicks inside don't close

        Loader {
            id: loader
            x: 16
            y: 16
            width: panel.w - 32
            active: pop.panelOpen
            sourceComponent: {
                switch (Shell.popout) {
                case "network": return networkC;
                case "bluetooth": return btC;
                case "audio": return audioC;
                case "battery": return batteryC;
                case "power": return powerC;
                default: return null;
                }
            }
        }
    }

    Component { id: networkC; NetworkPanel { width: loader.width } }
    Component { id: btC; BluetoothPanel { width: loader.width } }
    Component { id: audioC; AudioPanel { width: loader.width } }
    Component { id: batteryC; BatteryPanel { width: loader.width } }
    Component { id: powerC; PowerPanel { width: loader.width } }
}
