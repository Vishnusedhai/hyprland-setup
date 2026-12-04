import QtQuick
import qs.services
import qs.components

// One card in the Fonts chooser: a live specimen of the font.
//   slice:    a big "Aa"
//   selected: name + a sample made for the slot (interface text, terminal code, or the lock-screen clock)
Item {
    id: fc
    property var entry: null
    property string slot: "ui"
    property bool selected: false
    property real skew: 0
    readonly property string family: entry ? entry.family : ""
    readonly property bool installed: entry ? !!entry.installed : false
    readonly property real pad: skew + 28

    // soft themed backdrop
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Theme.mix(Theme.surfaceContainerHigh, Theme.primary, 0.10) }
            GradientStop { position: 1.0; color: Theme.mix(Theme.surfaceContainer, Theme.primary, 0.28) }
        }
    }

    // ── slice ──
    Text {
        visible: !fc.selected
        anchors.centerIn: parent
        anchors.horizontalCenterOffset: -fc.skew * 0.1
        text: "Aa"
        font.family: fc.family
        font.pixelSize: Math.min(fc.width * 0.42, 54)
        font.weight: Font.DemiBold
        color: Theme.fgSurface
        opacity: fc.installed ? 1 : 0.55
    }

    // ── big card ──
    Item {
        visible: fc.selected
        anchors.fill: parent

        Column {
            id: head
            x: fc.pad
            y: 22
            width: parent.width - fc.pad * 2
            spacing: 2
            Text {
                width: parent.width
                text: fc.entry ? fc.entry.name : ""
                font.family: fc.family
                font.pixelSize: 30
                font.weight: Font.DemiBold
                color: Theme.fgSurface
                elide: Text.ElideRight
            }
            Label {
                width: parent.width
                text: fc.entry ? fc.entry.note : ""
                size: 12.5
                color: Theme.fgSurfaceVariant
            }
        }

        // interface: pangram + alphabet
        Column {
            visible: fc.slot === "ui"
            x: fc.pad
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 18
            width: parent.width - fc.pad * 2
            spacing: 6
            Text {
                width: parent.width
                text: "The quick brown fox jumps over the lazy dog."
                wrapMode: Text.WordWrap
                font.family: fc.family
                font.pixelSize: Math.round(fc.height * 0.085)
                font.weight: Font.Medium
                color: Theme.fgSurface
                lineHeight: 1.05
            }
            Text {
                width: parent.width
                text: "ABCDEFGHIJKLMNOPQRSTUVWXYZ\nabcdefghijklmnopqrstuvwxyz  0123456789"
                font.family: fc.family
                font.pixelSize: Math.round(fc.height * 0.04)
                color: Theme.fgSurfaceVariant
            }
        }

        // terminal: a bit of code on a dark panel
        Rectangle {
            visible: fc.slot === "mono"
            x: fc.pad
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 22
            width: parent.width - fc.pad * 2
            height: code.implicitHeight + 28
            radius: 14
            color: Theme.alpha(Theme.surfaceContainerLow, 0.85)
            Text {
                id: code
                x: 16
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width - 32
                textFormat: Text.PlainText
                text: "$ fastfetch --logo arch\n"
                    + "const greet = (name) => `hi ${name}`;\n"
                    + "if (a != b && c >= d) return x => x * 2;\n"
                    + "0O 1lI {}[]() ~/.config/hypr  "
                    + String.fromCodePoint(0xF0387) + " " + String.fromCodePoint(0xF018D)
                font.family: fc.family
                font.pixelSize: Math.round(fc.height * 0.048)
                color: Theme.fgSurface
                lineHeight: 1.15
            }
        }

        // lock screen: the clock as it will look
        Column {
            visible: fc.slot === "lock"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.horizontalCenterOffset: -fc.skew * 0.1
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: 20
            spacing: -Math.round(fc.height * 0.02)
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatDate(clock.now, "dddd d MMMM")
                font.family: fc.family
                font.pixelSize: Math.round(fc.height * 0.055)
                font.weight: Font.DemiBold
                color: Theme.fgSurface
                opacity: 0.9
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: Qt.formatTime(clock.now, "hh:mm")
                font.family: fc.family
                font.pixelSize: Math.round(fc.height * 0.34)
                font.weight: Font.DemiBold
                font.letterSpacing: -fc.height * 0.006
                color: Theme.fgSurface
            }
        }

        // not installed yet
        Rectangle {
            visible: !fc.installed
            x: fc.pad - fc.skew * 0.6
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 16
            height: 28
            width: dlRow.implicitWidth + 22
            radius: 14
            color: Theme.alpha(Theme.primary, 0.20)
            Row {
                id: dlRow
                anchors.centerIn: parent
                spacing: 6
                Icon { anchors.verticalCenter: parent.verticalCenter; cp: Theme.ic.download; size: 14; color: Theme.primary }
                Label { anchors.verticalCenter: parent.verticalCenter; text: "Not installed · Enter downloads it (preview after)"; size: 11.5; bold: true; color: Theme.primary }
            }
        }
    }

    QtObject {
        id: clock
        property date now: new Date()
    }
    Timer {
        running: fc.selected && fc.slot === "lock" && fc.visible
        interval: 15000
        repeat: true
        onTriggered: clock.now = new Date()
    }
}
