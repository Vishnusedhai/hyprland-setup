import QtQuick
import Quickshell
import qs.services
import qs.components

// A short status message from hyprisland itself ("Theme · Tokyo Night", "Game mode on" ...).
// Shown inside the island as a wide pill: tinted icon disc + title + one line of detail.
Item {
    id: t
    property var info: Shell.toastData
    readonly property string tone: info ? info.tone : "normal"
    readonly property color accent: tone === "error" ? Theme.red : tone === "ok" ? Theme.green : Theme.islandAccent

    implicitWidth: Math.min(440, Math.max(240, 16 + 34 + 12 + Math.max(titleLbl.implicitWidth, bodyLbl.visible ? bodyLbl.implicitWidth : 0) + 22))
    implicitHeight: 50

    Rectangle {
        id: disc
        x: 8
        anchors.verticalCenter: parent.verticalCenter
        width: 34; height: 34; radius: 17
        color: Qt.rgba(t.accent.r, t.accent.g, t.accent.b, 0.22)
        border.width: 1
        border.color: Qt.rgba(t.accent.r, t.accent.g, t.accent.b, 0.35)
        Icon { anchors.centerIn: parent; cp: t.info ? t.info.cp : Theme.ic.info; size: 18; color: t.accent }
    }
    Column {
        anchors.left: disc.right
        anchors.leftMargin: 11
        anchors.right: parent.right
        anchors.rightMargin: 18
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
        Label { id: titleLbl; width: parent.width; text: t.info ? t.info.title : ""; color: Theme.islandFg; size: 13.5; bold: true }
        Label { id: bodyLbl; width: parent.width; text: t.info ? t.info.body : ""; color: Theme.islandDim; size: 12; visible: text !== "" }
    }
}
