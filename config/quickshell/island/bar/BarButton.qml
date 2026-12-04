import QtQuick
import qs.services
import qs.components

// A bar widget: icon (+ optional text) in a rounded hover capsule, Noctalia style.
Item {
    id: b
    property int cp: 0
    property string text: ""
    property color iconColor: Theme.fgSurface
    property color textColor: Theme.fgSurface
    property bool highlighted: false
    property real maxTextWidth: 120
    property int badge: 0
    signal clicked(real centerX)
    signal rightClicked(real centerX)
    signal middleClicked()
    signal scrolled(int delta)

    implicitHeight: Theme.barHeight - 8
    implicitWidth: b.text === "" ? implicitHeight : row.implicitWidth + 20

    Rectangle {
        anchors.fill: parent
        radius: height / 2
        color: b.highlighted ? Theme.alpha(Theme.primary, 0.22)
             : mouse.containsMouse ? Theme.glassHover : "transparent"
        Behavior on color { ColorAnimation { duration: 150 } }
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            cp: b.cp
            size: 16
            color: b.highlighted ? Theme.primary : b.iconColor
        }
        Label {
            anchors.verticalCenter: parent.verticalCenter
            visible: b.text !== ""
            text: b.text
            width: Math.min(implicitWidth, b.maxTextWidth)
            size: 12
            bold: true
            color: b.highlighted ? Theme.primary : b.textColor
        }
    }

    // Small count badge (notifications)
    Rectangle {
        visible: b.badge > 0
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 1
        anchors.topMargin: 1
        width: Math.max(15, badgeText.implicitWidth + 7)
        height: 15
        radius: 7.5
        color: Theme.primary
        Label {
            id: badgeText
            anchors.centerIn: parent
            text: b.badge > 99 ? "99+" : String(b.badge)
            color: Theme.fgPrimary
            size: 9.5
            bold: true
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
        cursorShape: Qt.PointingHandCursor
        onClicked: ev => {
            const cx = b.mapToItem(null, b.width / 2, 0).x;
            if (ev.button === Qt.RightButton) b.rightClicked(cx);
            else if (ev.button === Qt.MiddleButton) b.middleClicked();
            else b.clicked(cx);
        }
        onWheel: ev => b.scrolled(ev.angleDelta.y > 0 ? 1 : -1)
    }
}
