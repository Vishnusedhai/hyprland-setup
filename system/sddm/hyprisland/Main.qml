// hyprisland SDDM greeter (Qt6). Colors + wallpaper are synced from your desktop
// by `sudo hyprisland-sddm-sync` (run automatically when the wallpaper changes, if enabled).
import QtQuick

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: config.surface || "#121318"

    readonly property color cPrimary: config.primary || "#b4c5ff"
    readonly property color cOnPrimary: config.onPrimary || "#1a2d60"
    readonly property color cContainer: config.surfaceContainer || "#1e1f25"
    readonly property color cOnSurface: config.onSurface || "#e3e2e9"
    readonly property color cMuted: config.onSurfaceVariant || "#c5c6d0"
    readonly property color cError: config.error || "#ffb4ab"
    readonly property string fontName: config.font || "Inter"

    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property string message: ""

    Connections {
        target: sddm
        function onLoginFailed() {
            root.message = "Wrong password";
            password.text = "";
            shake.start();
            password.forceActiveFocus();
        }
    }

    // Wallpaper
    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.45 }

    // Clock
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.18
        spacing: 6
        Text {
            id: clock
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.cOnSurface
            font.family: root.fontName
            font.pixelSize: 120
            font.weight: Font.Bold
            text: Qt.formatTime(new Date(), "HH:mm")
        }
        Text {
            id: date
            anchors.horizontalCenter: parent.horizontalCenter
            color: root.cPrimary
            font.family: root.fontName
            font.pixelSize: 24
            text: Qt.formatDate(new Date(), "dddd, d MMMM")
        }
        Timer {
            interval: 1000; running: true; repeat: true
            onTriggered: {
                clock.text = Qt.formatTime(new Date(), "HH:mm");
                date.text = Qt.formatDate(new Date(), "dddd, d MMMM");
            }
        }
    }

    // Login card
    Rectangle {
        id: card
        width: 380
        height: col.implicitHeight + 48
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.55
        radius: 28
        color: Qt.rgba(root.cContainer.r, root.cContainer.g, root.cContainer.b, 0.85)
        border.width: 1
        border.color: Qt.rgba(1, 1, 1, 0.08)

        SequentialAnimation {
            id: shake
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -14; duration: 50 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 14; duration: 80 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: -8; duration: 70 }
            NumberAnimation { target: card; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 }
        }

        Column {
            id: col
            anchors.centerIn: parent
            width: parent.width - 48
            spacing: 14

            // User
            Rectangle {
                width: parent.width; height: 52; radius: 26
                color: Qt.rgba(1, 1, 1, 0.06)
                TextInput {
                    id: user
                    anchors.fill: parent
                    anchors.leftMargin: 22; anchors.rightMargin: 22
                    verticalAlignment: TextInput.AlignVCenter
                    color: root.cOnSurface
                    font.family: root.fontName
                    font.pixelSize: 16
                    text: userModel.lastUser
                    KeyNavigation.tab: password
                    onAccepted: password.forceActiveFocus()
                }
                Text {
                    anchors.left: parent.left; anchors.leftMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    visible: user.text === ""
                    text: "Username"
                    color: root.cMuted
                    font.family: root.fontName
                    font.pixelSize: 16
                }
            }

            // Password
            Rectangle {
                width: parent.width; height: 52; radius: 26
                color: Qt.rgba(1, 1, 1, 0.06)
                border.width: password.activeFocus ? 2 : 0
                border.color: root.cPrimary
                TextInput {
                    id: password
                    anchors.fill: parent
                    anchors.leftMargin: 22; anchors.rightMargin: 60
                    verticalAlignment: TextInput.AlignVCenter
                    color: root.cOnSurface
                    font.family: root.fontName
                    font.pixelSize: 16
                    echoMode: TextInput.Password
                    passwordCharacter: "●"
                    focus: true
                    KeyNavigation.tab: user
                    onAccepted: root.login()
                    onTextChanged: root.message = ""
                }
                Text {
                    anchors.left: parent.left; anchors.leftMargin: 22
                    anchors.verticalCenter: parent.verticalCenter
                    visible: password.text === ""
                    text: "Password"
                    color: root.cMuted
                    font.family: root.fontName
                    font.pixelSize: 16
                }
                Rectangle {
                    width: 40; height: 40; radius: 20
                    anchors.right: parent.right; anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    color: root.cPrimary
                    Text {
                        anchors.centerIn: parent
                        text: "→"
                        color: root.cOnPrimary
                        font.pixelSize: 20
                        font.weight: Font.Bold
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.login() }
                }
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: root.message !== ""
                text: root.message
                color: root.cError
                font.family: root.fontName
                font.pixelSize: 13
            }

            // Session picker: click to cycle
            Repeater {
                id: sessions
                model: sessionModel
                delegate: Item { property string sname: model.name; visible: false; width: 0; height: 0 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "Session:  " + (sessions.count > 0 && sessions.itemAt(root.sessionIndex) ? sessions.itemAt(root.sessionIndex).sname : "default") + "  ⟳"
                color: root.cMuted
                font.family: root.fontName
                font.pixelSize: 13
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.sessionIndex = (root.sessionIndex + 1) % Math.max(1, sessions.count)
                }
            }
        }
    }

    // Power buttons
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 32
        spacing: 12
        Repeater {
            model: [
                { label: "Suspend", act: "suspend", ok: sddm.canSuspend },
                { label: "Reboot", act: "reboot", ok: sddm.canReboot },
                { label: "Power off", act: "poweroff", ok: sddm.canPowerOff }
            ]
            delegate: Rectangle {
                visible: modelData.ok
                width: t.implicitWidth + 32; height: 40; radius: 20
                color: ma.containsMouse ? root.cPrimary : Qt.rgba(root.cContainer.r, root.cContainer.g, root.cContainer.b, 0.85)
                Text {
                    id: t
                    anchors.centerIn: parent
                    text: modelData.label
                    color: ma.containsMouse ? root.cOnPrimary : root.cOnSurface
                    font.family: root.fontName
                    font.pixelSize: 14
                }
                MouseArea {
                    id: ma
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (modelData.act === "suspend") sddm.suspend();
                        else if (modelData.act === "reboot") sddm.reboot();
                        else sddm.powerOff();
                    }
                }
            }
        }
    }

    function login() {
        root.message = "";
        sddm.login(user.text, password.text, root.sessionIndex);
    }

    Component.onCompleted: password.forceActiveFocus()
}
