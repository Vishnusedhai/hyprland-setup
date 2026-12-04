import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import qs.components

// Battery details + power profiles (if power-profiles-daemon is installed).
PanelBase {
    id: bp
    title: "Battery"
    property string profile: ""
    property bool hasProfiles: false

    Process {
        id: getProfile
        running: true
        command: ["sh", "-c", "command -v powerprofilesctl >/dev/null && powerprofilesctl get"]
        stdout: StdioCollector { onStreamFinished: { bp.profile = this.text.trim(); bp.hasProfiles = bp.profile !== ""; } }
    }

    Row {
        width: parent.width
        spacing: 14
        leftPadding: 4
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            cp: Theme.batteryIcon(Power.percent, Power.charging)
            size: 40
            color: Power.charging ? Theme.green : Power.percent < 0.15 ? Theme.red : Theme.primary
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Label { text: Math.round(Power.percent * 100) + "%"; size: 26; bold: true }
            Label { text: Power.timeLeft !== "" ? Power.timeLeft : (Power.charging ? "Plugged in" : "On battery"); color: Theme.fgSurfaceVariant; size: 12 }
        }
    }

    Row {
        visible: bp.hasProfiles
        width: parent.width
        spacing: 6
        topPadding: 6
        Repeater {
            model: [{ id: "power-saver", label: "Saver" }, { id: "balanced", label: "Balanced" }, { id: "performance", label: "Performance" }]
            delegate: Rectangle {
                required property var modelData
                width: (parent.width - 12) / 3
                height: 40
                radius: bp.profile === modelData.id ? 20 : 12
                Behavior on radius { SpringAnimation { spring: 5; damping: 0.45 } }
                color: bp.profile === modelData.id ? Theme.primary : Theme.surfaceContainerHighest
                Label {
                    anchors.centerIn: parent
                    text: modelData.label
                    size: 12.5
                    bold: true
                    color: bp.profile === modelData.id ? Theme.fgPrimary : Theme.fgSurface
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { bp.profile = modelData.id; Shell.run(["powerprofilesctl", "set", modelData.id]); }
                }
            }
        }
    }
}
