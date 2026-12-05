// hyprisland SDDM greeter (Qt6): the same look as the lock screen.
// Wallpaper, colors and fonts are synced from your desktop by `hyprisland-sddm-sync`
// (run when the theme changes, if you allowed it during install).
import QtQuick
import QtQuick.Effects

Rectangle {
    id: root
    width: 1920
    height: 1080
    color: "#000000"

    readonly property color cPrimary: config.primary || "#b4c5ff"
    readonly property color cError: config.error || "#ffb4ab"
    readonly property string uiFont: config.font || "Inter"
    readonly property string lockFont: config.lockFont || "Nunito"
    readonly property int clockWeight: parseInt(config.clockWeight || "900")
    readonly property bool h12: (config.clock12 || "0") === "1"
    readonly property real k: height / 1080          // same scale as the lock screen generator

    property int sessionIndex: sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0
    property int userIndex: userModel.lastIndex >= 0 ? userModel.lastIndex : 0
    property string userName: userModel.lastUser
    property string realName: ""
    property string avatar: ""
    property string message: ""
    property date now: new Date()

    function mixWhite(c, t) { return Qt.rgba(c.r + (1 - c.r) * t, c.g + (1 - c.g) * t, c.b + (1 - c.b) * t, 1); }
    function login() {
        root.message = "";
        sddm.login(root.userName, password.text, root.sessionIndex);
    }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.message = "Wrong password";
            password.text = "";
            shake.start();
            password.forceActiveFocus();
        }
    }
    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    // users: pick up the real name and picture of the selected one
    Repeater {
        model: userModel
        delegate: Item {
            required property int index
            required property string name
            required property string realName
            required property string icon
            visible: false
            readonly property bool chosen: index === root.userIndex
            onChosenChanged: if (chosen) { root.userName = name; root.realName = realName; root.avatar = icon; }
            Component.onCompleted: if (chosen) { root.userName = name; root.realName = realName; root.avatar = icon; }
        }
    }

    // ── wallpaper, sharp like the lock screen ──
    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
    }
    Rectangle { anchors.fill: parent; color: "#000000"; opacity: 0.14 }

    // ── date + glass clock ──
    Text {
        id: dateLine
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(96 * root.k)
        text: Qt.formatDate(root.now, "dddd d MMMM")
        color: Qt.rgba(1, 1, 1, 0.88)
        font.family: root.lockFont
        font.pixelSize: Math.round(29 * root.k)
        font.weight: Font.DemiBold
        style: Text.Raised
        styleColor: "#40000000"
    }
    Item {
        id: clockBox
        anchors.horizontalCenter: parent.horizontalCenter
        y: dateLine.y + Math.round(44 * root.k) + Math.round(12 * root.k) - digits.height * 0.17
        width: digits.implicitWidth
        height: digits.implicitHeight
        Text {
            id: digits
            visible: false
            layer.enabled: true
            text: Qt.formatTime(root.now, root.h12 ? "h:mm" : "hh:mm")
            font.family: root.lockFont
            font.pixelSize: Math.round(212 * root.k)
            font.weight: root.clockWeight
            color: "white"
        }
        MultiEffect {          // soft halo
            anchors.fill: digits
            source: digits
            blurEnabled: true
            blur: 0.7
            blurMax: 48
            colorization: 1.0
            colorizationColor: root.mixWhite(root.cPrimary, 0.65)
            opacity: 0.4
        }
        Rectangle {            // white-to-accent gradient, a little see-through at the bottom
            anchors.fill: digits
            layer.enabled: true
            layer.effect: MultiEffect { maskEnabled: true; maskSource: digits; maskThresholdMin: 0.4; maskSpreadAtMin: 0.3 }
            gradient: Gradient {
                GradientStop { position: 0.22; color: Qt.rgba(1, 1, 1, 0.96) }
                GradientStop { position: 0.85; color: Qt.rgba(root.mixWhite(root.cPrimary, 0.4).r, root.mixWhite(root.cPrimary, 0.4).g, root.mixWhite(root.cPrimary, 0.4).b, 0.70) }
            }
        }
    }

    // ── user, password ──
    Column {
        id: userCol
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(96 * root.k)
        spacing: Math.round(12 * root.k)

        Item {
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(68 * root.k); height: width
            Rectangle {
                id: avatarBg
                anchors.fill: parent
                radius: width / 2
                color: root.cPrimary
                Text {
                    anchors.centerIn: parent
                    visible: avatarImg.status !== Image.Ready
                    text: (root.realName || root.userName || "?").charAt(0).toUpperCase()
                    color: "white"
                    font.family: root.lockFont
                    font.pixelSize: parent.height * 0.48
                    font.weight: Font.Black
                }
            }
            Image {
                id: avatarImg
                anchors.fill: parent
                source: root.avatar ? "file://" + root.avatar : ""
                fillMode: Image.PreserveAspectCrop
                visible: false
                layer.enabled: true
            }
            MultiEffect {
                anchors.fill: parent
                source: avatarImg
                visible: avatarImg.status === Image.Ready
                maskEnabled: true
                maskSource: avatarMask
            }
            Rectangle { id: avatarMask; anchors.fill: parent; radius: width / 2; visible: false; layer.enabled: true }
            MouseArea {        // more than one user: click to switch
                anchors.fill: parent
                enabled: userModel.count > 1
                cursorShape: Qt.PointingHandCursor
                onClicked: root.userIndex = (root.userIndex + 1) % userModel.count
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.realName || root.userName
            color: "white"
            font.family: root.lockFont
            font.pixelSize: Math.round(21 * root.k)
            font.weight: Font.DemiBold
            style: Text.Raised
            styleColor: "#40000000"
        }
        Rectangle {
            id: pill
            anchors.horizontalCenter: parent.horizontalCenter
            width: Math.round(224 * root.k); height: Math.round(36 * root.k)
            radius: height / 2
            color: Qt.rgba(1, 1, 1, 0.16)
            border.width: 1
            border.color: root.message !== "" ? root.cError : keyboard.capsLock ? "#ff9f0a" : Qt.rgba(1, 1, 1, 0.24)
            SequentialAnimation {
                id: shake
                NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: -10; duration: 60 }
                NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: 10; duration: 60 }
                NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: -6; duration: 60 }
                NumberAnimation { target: pill; property: "anchors.horizontalCenterOffset"; to: 0; duration: 60 }
            }
            TextInput {
                id: password
                anchors.fill: parent
                anchors.leftMargin: 16; anchors.rightMargin: 36
                verticalAlignment: TextInput.AlignVCenter
                horizontalAlignment: TextInput.AlignHCenter
                echoMode: TextInput.Password
                passwordCharacter: "•"
                color: "white"
                font.family: root.uiFont
                font.pixelSize: Math.round(15 * root.k)
                focus: true
                clip: true
                onAccepted: root.login()
                Text {
                    anchors.centerIn: parent
                    visible: password.text.length === 0
                    text: root.message !== "" ? root.message : keyboard.capsLock ? "Caps Lock is on" : "Enter Password"
                    color: Qt.rgba(1, 1, 1, 0.7)
                    font: password.font
                }
            }
            Rectangle {      // arrow button
                anchors.right: parent.right
                anchors.rightMargin: 4
                anchors.verticalCenter: parent.verticalCenter
                width: parent.height - 8; height: width; radius: width / 2
                color: password.text.length > 0 ? Qt.rgba(1, 1, 1, 0.9) : Qt.rgba(1, 1, 1, 0.18)
                Text { anchors.centerIn: parent; text: "→"; color: password.text.length > 0 ? "#000" : "white"; font.pixelSize: parent.height * 0.6 }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.login() }
            }
        }
        Text {               // session: click to change
            anchors.horizontalCenter: parent.horizontalCenter
            visible: sessionModel.rowCount() > 1
            text: (sessionNames.itemAt(root.sessionIndex) ? sessionNames.itemAt(root.sessionIndex).name : "") + "  ▾"
            color: Qt.rgba(1, 1, 1, 0.7)
            font.family: root.uiFont
            font.pixelSize: Math.round(12 * root.k)
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.sessionIndex = (root.sessionIndex + 1) % sessionModel.rowCount() }
        }
    }
    Repeater { id: sessionNames; model: sessionModel; delegate: Item { required property string name; visible: false } }

    // ── Sleep · Restart · Shut Down ──
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Math.round(26 * root.k)
        spacing: Math.round(44 * root.k)
        Repeater {
            model: [
                { label: "Sleep", act: "suspend", ok: sddm.canSuspend },
                { label: "Restart", act: "reboot", ok: sddm.canReboot },
                { label: "Shut Down", act: "poweroff", ok: sddm.canPowerOff }
            ]
            delegate: Text {
                required property var modelData
                visible: modelData.ok
                text: modelData.label
                color: hover.containsMouse ? "white" : Qt.rgba(1, 1, 1, 0.72)
                font.family: root.uiFont
                font.pixelSize: Math.round(15 * root.k)
                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.act === "suspend" ? sddm.suspend() : modelData.act === "reboot" ? sddm.reboot() : sddm.powerOff()
                }
            }
        }
    }

    Component.onCompleted: password.forceActiveFocus()
}
