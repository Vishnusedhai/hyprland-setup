import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import qs.services
import qs.components

// ╭──────────────────────────────────────────────────────────╮
// │  Floating glass bar. The middle is left empty: the        │
// │  dynamic island sits there.                               │
// ╰──────────────────────────────────────────────────────────╯
PanelWindow {
    id: bar
    required property var modelData
    screen: modelData
    readonly property string screenName: modelData ? modelData.name : ""

    anchors { top: true; left: true; right: true }
    margins { top: Theme.barMargin; left: Theme.barMargin + 2; right: Theme.barMargin + 2 }
    implicitHeight: Theme.barHeight
    exclusiveZone: Theme.barHeight + Theme.barMargin
    color: "transparent"
    WlrLayershell.namespace: "hyprisland-bar"
    WlrLayershell.layer: WlrLayer.Top

    // Caffeine: keep the screen awake
    IdleInhibitor { window: bar; enabled: Toggles.caffeine }

    function pop(name, cx) { Shell.togglePopout(name, bar.screenName, cx + bar.margins.left); }

    // Glass pill: translucent tint (Hyprland blurs behind it), a light top edge and a soft shadow
    Item {
        anchors.fill: parent
        layer.enabled: true
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#55000000"; shadowBlur: 0.8; shadowVerticalOffset: 3 }

        Rectangle {
            anchors.fill: parent
            radius: Theme.barRadius
            color: Theme.glass
            Behavior on color { CAnim { token: "effectsSlow" } }
        }
        // subtle sheen: lighter at the top, fades out
        Rectangle {
            anchors.fill: parent
            radius: Theme.barRadius
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.themeMode === "light" ? 0.22 : 0.06) }
                GradientStop { position: 0.6; color: Qt.rgba(1, 1, 1, 0) }
            }
        }
        Rectangle {
            anchors.fill: parent
            radius: Theme.barRadius
            color: "transparent"
            border.width: 1
            border.color: Theme.glassEdge
        }
    }

    // ── Left: launcher · style · workspaces ──
    Row {
        anchors.left: parent.left
        anchors.leftMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        BarGroup {
            BarButton {
                cp: Theme.ic.arch
                iconColor: Theme.primary
                onClicked: Shell.script("launcher.sh")
                onRightClicked: Shell.toggleRoller("walls")
            }
            BarButton {
                cp: Theme.ic.palette
                highlighted: Shell.rollerOpen
                onClicked: Shell.toggleRoller("walls")
                onRightClicked: Shell.toggleRoller("themes")
            }
        }
        Workspaces { screenName: bar.screenName }
    }

    // ── Right: tray · status cluster · notifications · quick settings · power ──
    Row {
        anchors.right: parent.right
        anchors.rightMargin: 4
        anchors.verticalCenter: parent.verticalCenter
        spacing: 6

        Tray { barWindow: bar; anchors.verticalCenter: parent.verticalCenter }

        // updates waiting (from updates.sh); orange when Arch news needs reading first
        BarGroup {
            visible: Updates.count > 0 || Updates.importantNews > 0
            BarButton {
                cp: Updates.importantNews > 0 ? Theme.ic.alert : Theme.ic.download
                text: Updates.count > 0 ? String(Updates.count) : ""
                iconColor: Updates.importantNews > 0 ? Theme.orange : Updates.stale ? Theme.alpha(Theme.fgSurface, 0.5) : Theme.primary
                onClicked: Updates.importantNews > 0 ? Updates.openNews() : Updates.run()
                onRightClicked: Updates.importantNews > 0 ? Updates.dismiss() : Updates.checkNow()
            }
        }

        // phone (KDE Connect): battery; click for phone actions, right-click rings it
        BarGroup {
            visible: Phone.connected
            BarButton {
                cp: Theme.ic.phone
                text: Phone.charge >= 0 ? Phone.charge + "%" : ""
                iconColor: Phone.charging ? Theme.green : Phone.charge >= 0 && Phone.charge <= 15 ? Theme.red : Theme.fgSurface
                onClicked: Shell.toggleLauncher(">phone")
                onRightClicked: Phone.ring()
            }
        }

        BarGroup {
            BarButton {
                cp: Net.icon
                iconColor: Net.connected ? Theme.fgSurface : Theme.alpha(Theme.fgSurface, 0.45)
                highlighted: Shell.popout === "network" && Shell.popoutScreen === bar.screenName
                onClicked: cx => bar.pop("network", cx)
                onRightClicked: Shell.run(["nm-connection-editor"])
            }
            BarButton {
                visible: Bt.available
                cp: !Bt.enabled ? Theme.ic.btOff : Bt.connected.length > 0 ? Theme.ic.btConnected : Theme.ic.bt
                iconColor: Bt.enabled ? Theme.fgSurface : Theme.alpha(Theme.fgSurface, 0.45)
                highlighted: Shell.popout === "bluetooth" && Shell.popoutScreen === bar.screenName
                onClicked: cx => bar.pop("bluetooth", cx)
                onRightClicked: Shell.run(["blueman-manager"])
            }
            BarButton {
                cp: Theme.volumeIcon(Audio.volume, Audio.muted)
                iconColor: Audio.muted ? Theme.alpha(Theme.fgSurface, 0.45) : Theme.fgSurface
                highlighted: Shell.popout === "audio" && Shell.popoutScreen === bar.screenName
                onClicked: cx => bar.pop("audio", cx)
                onMiddleClicked: Audio.toggleMute()
                onRightClicked: Shell.run(["pavucontrol"])
                onScrolled: d => Audio.setVolume(Audio.volume + d * 0.05)
            }
            BarButton {
                visible: Power.hasBacklight
                cp: Theme.ic.brightness
                highlighted: false
                onClicked: cx => bar.pop("audio", cx)
                onScrolled: d => { Power.setBrightness(Power.brightness + d * 0.05); Shell.flash("brightness", Power.brightness, false); }
            }
            BarButton {
                visible: Power.hasBattery
                cp: Theme.batteryIcon(Power.percent, Power.charging)
                text: Math.round(Power.percent * 100) + "%"
                iconColor: Power.charging ? Theme.green : Power.percent < 0.15 ? Theme.red : Theme.fgSurface
                highlighted: Shell.popout === "battery" && Shell.popoutScreen === bar.screenName
                onClicked: cx => bar.pop("battery", cx)
            }
        }

        BarGroup {
            BarButton {
                cp: Notifs.dnd ? Theme.ic.bellOff : Theme.ic.bell
                badge: Notifs.dnd ? 0 : Notifs.unread
                highlighted: Shell.expanded && Shell.page === "notifications"
                onClicked: Shell.toggleExpanded("notifications", bar.screenName)
                onRightClicked: Notifs.dnd = !Notifs.dnd
            }
            BarButton {
                cp: Theme.ic.tune
                highlighted: Shell.expanded && Shell.page !== "notifications"
                onClicked: Shell.toggleExpanded("home", bar.screenName)
            }
            BarButton {
                cp: Theme.ic.power
                iconColor: Theme.error
                highlighted: Shell.popout === "power" && Shell.popoutScreen === bar.screenName
                onClicked: cx => bar.pop("power", cx)
            }
        }
    }
}
