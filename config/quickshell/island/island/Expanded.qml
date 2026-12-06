import QtQuick
import Quickshell
import qs.services
import qs.components

// The big island: tabs for Home (media, toggles, sliders), Notifications and System.
Item {
    id: ex
    implicitWidth: 560
    implicitHeight: tabs.height + 14 + pageHeight + 22
    property real maxHeight: 700

    readonly property real pageHeight: Math.min(maxHeight - 80,
        Shell.page === "notifications" ? notifPage.implicitHeight
      : Shell.page === "system" ? sysPage.implicitHeight
      : homePage.implicitHeight)

    SystemClock { id: clock; precision: SystemClock.Minutes }

    // ── Tabs ──
    Row {
        id: tabs
        x: 18
        y: 16
        height: 34
        spacing: 6
        Repeater {
            model: [
                { id: "home", label: "Home", cp: Theme.ic.home },
                { id: "notifications", label: Notifs.count > 0 ? "Notifications · " + Notifs.count : "Notifications", cp: Theme.ic.bell },
                { id: "system", label: "System", cp: Theme.ic.cpu }
            ]
            delegate: Rectangle {
                id: tab
                required property var modelData
                readonly property bool sel: Shell.page === modelData.id
                height: 34
                width: tabRow.implicitWidth + 26
                radius: 17
                color: sel ? Theme.primary : tabMouse.containsMouse ? Theme.islandRaised : Theme.islandCard
                Behavior on color { CAnim { token: "effectsFast" } }
                Row {
                    id: tabRow
                    anchors.centerIn: parent
                    spacing: 6
                    Icon { anchors.verticalCenter: parent.verticalCenter; cp: tab.modelData.cp; size: 15; color: tab.sel ? Theme.fgPrimary : Theme.islandFg }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: tab.modelData.label; size: 12.5; bold: true; color: tab.sel ? Theme.fgPrimary : Theme.islandFg }
                }
                MouseArea {
                    id: tabMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: { Shell.page = tab.modelData.id; if (tab.modelData.id === "notifications") Notifs.unread = 0; }
                }
            }
        }
    }
    Label {
        anchors.right: parent.right
        anchors.rightMargin: 22
        anchors.verticalCenter: tabs.verticalCenter
        text: Qt.formatDateTime(clock.date, "ddd d MMM")
        color: Theme.islandDim
        size: 12.5
    }

    Item {
        id: pages
        x: 18
        y: tabs.y + tabs.height + 14
        width: parent.width - 36
        height: ex.pageHeight
        clip: true

        // ── Home ──
        Column {
            id: homePage
            width: parent.width
            spacing: 16
            opacity: Shell.page === "home" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { Anim { token: "effectsFast" } }

            Item {
                width: parent.width
                height: 58
                Column {
                    anchors.verticalCenter: parent.verticalCenter
                    Label { text: Qt.formatDateTime(clock.date, "HH:mm"); color: Theme.islandFg; size: 38; font.weight: Font.Medium }
                    Label { text: Qt.formatDateTime(clock.date, "dddd, d MMMM"); color: Theme.islandDim; size: 12.5 }
                }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Rectangle {
                        visible: Power.hasBattery
                        height: 34
                        width: batRow.implicitWidth + 22
                        radius: 17
                        color: Theme.islandCard
                        Row {
                            id: batRow
                            anchors.centerIn: parent
                            spacing: 6
                            Icon { anchors.verticalCenter: parent.verticalCenter; cp: Theme.batteryIcon(Power.percent, Power.charging); size: 16; color: Power.charging ? Theme.green : Theme.islandFg }
                            Label { anchors.verticalCenter: parent.verticalCenter; text: Math.round(Power.percent * 100) + "%"; color: Theme.islandFg; size: 12.5; bold: true }
                        }
                    }
                    Rectangle {
                        visible: Phone.connected
                        height: 34
                        width: phRow.implicitWidth + 22
                        radius: 17
                        color: phMouse.containsMouse ? Theme.islandRaised : Theme.islandCard
                        Row {
                            id: phRow
                            anchors.centerIn: parent
                            spacing: 6
                            Icon { anchors.verticalCenter: parent.verticalCenter; cp: Theme.ic.phone; size: 16; color: Phone.charging ? Theme.green : Theme.islandFg }
                            Label { anchors.verticalCenter: parent.verticalCenter; text: Phone.charge >= 0 ? Phone.charge + "%" : Phone.name; color: Theme.islandFg; size: 12.5; bold: true }
                        }
                        MouseArea { id: phMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Shell.toggleLauncher(">phone") }
                    }
                    IconButton { size: 34; cp: Theme.ic.palette; fg: Theme.islandFg; bgColor: Theme.islandCard; hoverColor: Theme.islandRaised; onClicked: Shell.toggleRoller("themes") }
                    IconButton { size: 34; cp: Theme.ic.camera; fg: Theme.islandFg; bgColor: Theme.islandCard; hoverColor: Theme.islandRaised; onClicked: Toggles.toggle("screenshot") }
                    IconButton { size: 34; cp: Theme.ic.lock; fg: Theme.islandFg; bgColor: Theme.islandCard; hoverColor: Theme.islandRaised; onClicked: { Shell.closeAll(); Shell.script("session-action.sh", ["lock"]); } }
                }
            }

            Loader { width: parent.width; source: "Glance.qml" }

            MediaBlock {
                visible: Media.has
                width: parent.width
            }

            // every running timer, with controls
            Column {
                visible: Timers.active
                width: parent.width
                spacing: 6
                Repeater {
                    model: Timers.list
                    delegate: Rectangle {
                        required property var modelData
                        width: parent.width
                        height: 46
                        radius: 16
                        color: Theme.islandCard
                        Icon {
                            id: tIco
                            x: 14; anchors.verticalCenter: parent.verticalCenter
                            size: 17
                            color: modelData.kind === "pomodoro" && modelData.phase === "break" ? Theme.green : Theme.orange
                            cp: modelData.kind === "stopwatch" ? Theme.ic.timer : modelData.kind === "pomodoro" ? Theme.ic.hourglass : Theme.ic.timerOutline
                        }
                        Label {
                            anchors.left: tIco.right; anchors.leftMargin: 10
                            anchors.right: tBtns.left; anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: modelData.label + (modelData.kind === "pomodoro" ? "  ·  round " + modelData.round : "") + (modelData.paused ? "  ·  paused" : "")
                            color: Theme.islandFg; size: 12.5
                        }
                        Row {
                            id: tBtns
                            anchors.right: parent.right; anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 2
                            Label {
                                anchors.verticalCenter: parent.verticalCenter
                                text: Timers.now > 0 ? Timers.text(modelData) : ""
                                color: Theme.islandFg
                                size: 15
                                bold: true
                                font.features: ({ "tnum": 1 })
                            }
                            Item { width: 6; height: 1 }
                            IconButton { size: 32; cp: modelData.paused ? Theme.ic.play : Theme.ic.pause; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Timers.toggle(modelData.id) }
                            IconButton { size: 32; cp: Theme.ic.close; fg: Theme.islandFg; hoverColor: Theme.islandRaised; onClicked: Timers.cancel(modelData.id) }
                        }
                    }
                }
            }

            ToggleGrid { width: parent.width }

            Slider {
                width: parent.width
                dark: true
                cp: Theme.volumeIcon(Audio.volume, Audio.muted)
                value: Math.min(1, Audio.volume)
                muted: Audio.muted
                onMoved: v => Audio.setVolume(v)
                onIconClicked: Audio.toggleMute()
            }
            Slider {
                visible: Power.hasBacklight
                width: parent.width
                dark: true
                cp: Theme.ic.brightness
                value: Power.brightness
                onMoved: v => Power.setBrightness(v)
            }
            // keyboard backlight (only on laptops that have one); click the icon to switch it off/on
            Slider {
                visible: Power.hasKbd
                width: parent.width
                dark: true
                cp: Power.kbdLevel > 0 ? Theme.ic.kbdLight : Theme.ic.kbdLightOff
                value: Power.kbdValue
                muted: Power.kbdLevel === 0
                onMoved: v => Power.setKbd(v)
                onIconClicked: Power.toggleKbd()
            }
        }

        // ── Notifications ──
        Item {
            id: notifPage
            width: parent.width
            implicitHeight: Notifs.count === 0 ? 150 : Math.min(470, notifCol.implicitHeight) + 46
            opacity: Shell.page === "notifications" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { Anim { token: "effectsFast" } }

            Item {
                width: parent.width
                height: 36
                Label { anchors.verticalCenter: parent.verticalCenter; text: Notifs.dnd ? "Focus is on — notifications are silent" : "Recent"; color: Theme.islandDim; size: 12.5 }
                Row {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 6
                    IconButton { size: 32; cp: Notifs.dnd ? Theme.ic.bellOff : Theme.ic.bell; checked: Notifs.dnd; fg: Notifs.dnd ? Theme.fgPrimary : Theme.islandFg; bgColor: Notifs.dnd ? Theme.primary : Theme.islandCard; hoverColor: Theme.islandRaised; onClicked: Notifs.dnd = !Notifs.dnd }
                    IconButton { visible: Notifs.count > 0; size: 32; cp: Theme.ic.clearAll; fg: Theme.islandFg; bgColor: Theme.islandCard; hoverColor: Theme.islandRaised; onClicked: Notifs.clearAll() }
                }
            }
            Column {
                visible: Notifs.count === 0
                anchors.centerIn: parent
                spacing: 6
                Icon { anchors.horizontalCenter: parent.horizontalCenter; cp: Theme.ic.bell; size: 30; color: Theme.islandHover }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: "No notifications"; color: Theme.islandDim; size: 13 }
            }
            Flickable {
                y: 46
                width: parent.width
                height: parent.implicitHeight - 46
                contentHeight: notifCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                Column {
                    id: notifCol
                    width: parent.width
                    spacing: 6
                    Repeater {
                        model: Notifs.list
                        delegate: NotifCard {
                            required property var modelData
                            width: notifCol.width
                            n: modelData
                            dark: true
                        }
                    }
                }
            }
        }

        // ── System ──
        Column {
            id: sysPage
            width: parent.width
            spacing: 14
            opacity: Shell.page === "system" ? 1 : 0
            visible: opacity > 0.01
            Behavior on opacity { Anim { token: "effectsFast" } }
            onVisibleChanged: Sys.active = visible
            Component.onCompleted: Sys.active = visible

            Row {
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 12
                Gauge { cp: Theme.ic.cpu; label: "CPU"; value: Sys.cpu; detail: Math.round(Sys.cpu * 100) + "%" }
                Gauge { cp: Theme.ic.memory; label: Sys.memUsedGb.toFixed(1) + " / " + Sys.memTotalGb.toFixed(0) + " GB"; value: Sys.mem; detail: Math.round(Sys.mem * 100) + "%"; color: Theme.tertiary }
                Gauge { cp: Theme.ic.temp; label: "Temp"; value: Sys.temp / 100; detail: Math.round(Sys.temp) + "°"; color: Sys.temp > 80 ? Theme.red : Theme.orange }
                Gauge { cp: Theme.ic.disk; label: Sys.diskText || "Disk"; value: Sys.disk; detail: Math.round(Sys.disk * 100) + "%"; color: Theme.green }
            }
            Rectangle {
                width: parent.width
                height: 40
                radius: 14
                color: Theme.islandCard
                Row {
                    anchors.centerIn: parent
                    spacing: 8
                    Icon { anchors.verticalCenter: parent.verticalCenter; cp: Theme.ic.clock; size: 16; color: Theme.islandDim }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: "Up " + Sys.uptime; color: Theme.islandFg; size: 13 }
                }
            }
            Rectangle {
                width: parent.width
                height: cal.implicitHeight + 24
                radius: 18
                color: Theme.islandCard
                CalendarView { id: cal; x: 12; y: 12; width: parent.width - 24 }
            }
        }
    }
}
