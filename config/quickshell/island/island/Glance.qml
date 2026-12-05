import QtQuick
import Quickshell
import qs.services
import qs.components

// Home page "at a glance" row: weather (or a box to type your city) + next events.
Row {
    id: g
    spacing: 10
    readonly property real cardH: 104
    readonly property bool showAgenda: Agenda.available

    // ── Weather ──
    Rectangle {
        width: g.showAgenda ? (g.width - g.spacing) * 0.46 : g.width
        height: g.cardH
        radius: 18
        color: Theme.islandCard
        clip: true

        // not set up yet: type a city
        Column {
            visible: !Weather.configured || Weather.error === "not-found"
            anchors.left: parent.left; anchors.leftMargin: 14
            anchors.right: parent.right; anchors.rightMargin: 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8
            Row {
                spacing: 6
                Icon { anchors.verticalCenter: parent.verticalCenter; cp: Theme.ic.wPartly; size: 16; color: Theme.islandAccent }
                Label { text: Weather.error === "not-found" ? "City not found — try again" : "Weather: type your city"; color: Theme.islandDim; size: 12 }
            }
            Rectangle {
                width: parent.width
                height: 34
                radius: 12
                color: cityMouse.containsMouse ? Theme.islandHover : Theme.islandRaised
                Label {
                    anchors.left: parent.left; anchors.leftMargin: 12
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Type your city…"
                    color: Theme.islandDim
                    size: 13
                }
                // typing happens in the search box (it owns the keyboard): "city Kathmandu, Nepal"
                MouseArea { id: cityMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.IBeamCursor; onClicked: Shell.toggleLauncher("city ") }
            }
        }

        // the forecast
        Item {
            visible: Weather.configured && Weather.ready && Weather.error !== "not-found"
            anchors.fill: parent
            anchors.margins: 14
            Icon {
                id: wIcon
                anchors.left: parent.left
                anchors.top: parent.top
                cp: Weather.current ? Weather.info(Weather.current.code, Weather.current.isDay).icon : 0
                size: 34
                color: Theme.islandAccent
            }
            Column {
                anchors.left: wIcon.right; anchors.leftMargin: 10
                anchors.right: parent.right
                anchors.top: parent.top
                spacing: 0
                Label { text: Weather.current ? Weather.temp(Weather.current.temp) : ""; color: Theme.islandFg; size: 24; font.weight: Font.Medium }
                Label {
                    width: parent.width
                    text: Weather.current ? Weather.info(Weather.current.code, Weather.current.isDay).label + "  ·  " + Weather.city + (Weather.stale ? "  ·  offline" : "") : ""
                    color: Theme.islandDim
                    size: 11.5
                }
            }
            // next days
            Row {
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                spacing: 12
                Repeater {
                    model: Weather.days.slice(0, g.showAgenda ? 3 : 5)
                    delegate: Row {
                        required property var modelData
                        required property int index
                        spacing: 4
                        Label { anchors.verticalCenter: parent.verticalCenter; text: Weather.dayName(modelData.date, index); color: Theme.islandDim; size: 11 }
                        Icon { anchors.verticalCenter: parent.verticalCenter; cp: Weather.info(modelData.code, true).icon; size: 13; color: Theme.islandFg }
                        Label { anchors.verticalCenter: parent.verticalCenter; text: Math.round(modelData.max) + "°"; color: Theme.islandFg; size: 11; bold: true }
                    }
                }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Weather.refresh(true) }
        }
        // configured, nothing yet (first fetch, or offline with no cache)
        Label {
            visible: Weather.configured && !Weather.ready && Weather.error !== "not-found"
            anchors.centerIn: parent
            text: Weather.error === "offline" ? "Weather: offline" : "Loading weather…"
            color: Theme.islandDim
            size: 12
        }
    }

    // ── Agenda ──
    Rectangle {
        visible: g.showAgenda
        width: (g.width - g.spacing) * 0.54
        height: g.cardH
        radius: 18
        color: Theme.islandCard
        Column {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 6
            Row {
                spacing: 6
                Icon { anchors.verticalCenter: parent.verticalCenter; cp: Theme.ic.calendar; size: 14; color: Theme.islandAccent }
                Label { text: "Up next"; color: Theme.islandDim; size: 11.5; bold: true }
            }
            Label {
                visible: Agenda.upcoming.length === 0
                text: "Nothing in the next 7 days"
                color: Theme.islandDim
                size: 12
            }
            Repeater {
                model: Agenda.upcoming.slice(0, 2)
                delegate: Row {
                    required property var modelData
                    spacing: 8
                    width: parent.width
                    Rectangle { width: 3; height: 28; radius: 1.5; color: Theme.islandAccent; anchors.verticalCenter: parent.verticalCenter }
                    Column {
                        width: parent.width - 11
                        Label { width: parent.width; text: modelData.title; color: Theme.islandFg; size: 12.5; bold: true }
                        Label { width: parent.width; text: Agenda.when(modelData); color: Theme.islandDim; size: 11 }
                    }
                }
            }
        }
    }
}
