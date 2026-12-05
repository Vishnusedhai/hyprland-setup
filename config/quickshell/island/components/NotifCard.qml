import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications
import qs.services

// One notification. `dark` = styled for the black island.
// Swipe sideways to dismiss; click to open; action buttons below.
Item {
    id: root
    property var n: null
    property bool dark: true
    property bool showClose: true
    signal activated()

    implicitHeight: body.implicitHeight + 24

    readonly property bool critical: n !== null && n.urgency === NotificationUrgency.Critical
    readonly property color cardColor: dark ? Theme.islandCard : Theme.surfaceContainerHigh
    readonly property color fg: dark ? Theme.islandFg : Theme.fgSurface
    readonly property color fgDim: dark ? Theme.islandDim : Theme.fgSurfaceVariant

    // What to show on the left, best first:
    //   1. a picture sent with the notification (screenshot, album art, avatar) → fills the tile
    //   2. the app's themed icon → drawn crisp at native size on a soft tile
    //   3. a Material glyph (known icon names) or the app's first letter
    function toUrl(p) {
        if (!p) return "";
        if (p.startsWith("/")) return "file://" + p;
        if (p.startsWith("file://") || p.startsWith("image://") || p.startsWith("http")) return p;
        return "";
    }
    readonly property string picture: {
        if (!n) return "";
        if (n.image && n.image !== "") return n.image;
        const h = n.hints || {};
        const ip = h["image-path"] || h["image_path"] || "";
        if (ip !== "") return toUrl(ip) || Quickshell.iconPath(ip, true);
        return toUrl(n.appIcon || "");              // some apps pass a file path as the icon
    }
    readonly property string themedIcon: {
        if (!n) return "";
        const ic = n.appIcon || "";
        if (ic === "" || toUrl(ic) !== "") {
            const de = n.desktopEntry || "";
            return de !== "" ? Quickshell.iconPath(de, true) : "";
        }
        return Quickshell.iconPath(ic, true);
    }
    readonly property int glyph: n ? Theme.iconFor(n.appIcon) : 0

    Rectangle {
        id: card
        width: parent.width
        height: parent.height
        radius: 20
        color: root.cardColor
        border.width: root.critical ? 1.5 : 0
        border.color: Theme.red
        opacity: 1 - Math.min(0.85, Math.abs(x) / width)
        Behavior on x { enabled: !swipe.active; Spring { token: "spatialFast" } }

        DragHandler {
            id: swipe
            yAxis.enabled: false
            onActiveChanged: {
                if (active) return;
                if (Math.abs(card.x) > card.width * 0.3) Notifs.dismiss(root.n);
                else card.x = 0;
            }
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: { Notifs.invokeDefault(root.n); root.activated(); }
        }

        Row {
            id: body
            x: 12
            y: 12
            width: parent.width - 24
            spacing: 12

            Item {
                width: 44
                height: 44

                ClippingRectangle {
                    id: tile
                    anchors.fill: parent
                    radius: 13
                    color: root.dark ? Theme.islandRaised : Theme.primaryContainer

                    // 1. picture
                    Image {
                        id: pic
                        anchors.fill: parent
                        source: root.picture
                        fillMode: Image.PreserveAspectCrop
                        sourceSize.width: 176
                        sourceSize.height: 176
                        smooth: true
                        mipmap: true
                        asynchronous: true
                        visible: status === Image.Ready
                    }
                    // 2. themed app icon
                    IconImage {
                        id: appIco
                        anchors.centerIn: parent
                        implicitSize: 30
                        source: pic.visible ? "" : root.themedIcon
                        mipmap: true
                        asynchronous: true
                        visible: !pic.visible && status === Image.Ready
                    }
                    // 3. glyph / letter
                    Icon {
                        anchors.centerIn: parent
                        visible: !pic.visible && !appIco.visible && root.glyph !== 0
                        cp: root.glyph
                        size: 22
                        color: root.dark ? Theme.islandAccent : Theme.fgPrimaryContainer
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: !pic.visible && !appIco.visible && root.glyph === 0
                        text: root.n && Notifs.displayApp(root.n) ? Notifs.displayApp(root.n).charAt(0).toUpperCase() : "!"
                        color: root.dark ? Theme.islandFg : Theme.fgPrimaryContainer
                        size: 18
                        bold: true
                    }
                }
                // Small app badge on top of a picture (like Android)
                Rectangle {
                    visible: pic.visible && badgeIco.status === Image.Ready
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: -4
                    anchors.bottomMargin: -4
                    width: 20; height: 20; radius: 10
                    color: Theme.surface
                    IconImage {
                        id: badgeIco
                        anchors.centerIn: parent
                        implicitSize: 14
                        source: pic.visible ? root.themedIcon : ""
                        mipmap: true
                        asynchronous: true
                    }
                }
            }

            Column {
                width: parent.width - 56
                spacing: 2

                Item {
                    width: parent.width
                    height: 18
                    Label {
                        anchors.left: parent.left
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - 60
                        // phone notifications: "WhatsApp · Pixel 8" with a phone glyph
                        text: root.n ? ((Notifs.fromPhone(root.n) ? String.fromCodePoint(Theme.ic.phone) + "  " : "")
                                        + (Notifs.displayApp(root.n) || "Notification")
                                        + (Notifs.fromPhone(root.n) && Notifs.phoneName(root.n) ? "  ·  " + Notifs.phoneName(root.n) : "")) : ""
                        color: root.fgDim
                        size: 11.5
                    }
                    Label {
                        anchors.right: parent.right
                        anchors.rightMargin: root.showClose ? 26 : 0
                        anchors.verticalCenter: parent.verticalCenter
                        text: Notifs.ago(root.n)
                        color: root.fgDim
                        size: 11.5
                    }
                    IconButton {
                        visible: root.showClose
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        size: 22
                        cp: Theme.ic.close
                        fg: root.fgDim
                        hoverColor: Theme.alpha(root.fg, 0.12)
                        onClicked: Notifs.dismiss(root.n)
                    }
                }
                Label {
                    width: parent.width
                    visible: text !== ""
                    text: root.n ? root.n.summary : ""
                    color: root.fg
                    size: 14
                    bold: true
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                }
                Label {
                    width: parent.width
                    visible: text !== ""
                    text: root.n ? root.n.body : ""
                    textFormat: Text.StyledText
                    color: root.fgDim
                    size: 12.5
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                }
                Flow {
                    width: parent.width
                    spacing: 6
                    topPadding: 6
                    visible: acts.count > 0
                    Repeater {
                        id: acts
                        model: {
                            if (!root.n || !root.n.actions) return [];
                            const out = [];
                            for (let i = 0; i < root.n.actions.length; i++)
                                if (root.n.actions[i].identifier !== "default") out.push(root.n.actions[i]);
                            return out;
                        }
                        delegate: Rectangle {
                            required property var modelData
                            height: 30
                            width: actLabel.implicitWidth + 26
                            radius: 15
                            color: actMouse.containsMouse ? (root.dark ? Theme.islandHover : Theme.primary) : (root.dark ? Theme.islandRaised : Theme.secondaryContainer)
                            Label {
                                id: actLabel
                                anchors.centerIn: parent
                                text: modelData.text
                                color: root.dark ? Theme.islandFg : (actMouse.containsMouse ? Theme.fgPrimary : Theme.fgSecondaryContainer)
                                size: 12.5
                                bold: true
                            }
                            MouseArea {
                                id: actMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { modelData.invoke(); root.activated(); }
                            }
                        }
                    }
                }
            }
        }
    }
}
