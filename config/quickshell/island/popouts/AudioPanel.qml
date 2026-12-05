import QtQuick
import Quickshell
import Quickshell.Widgets
import qs.services
import qs.components

// Volume, microphone, brightness and output device.
PanelBase {
    title: "Sound & display"

    Label { text: "Output"; color: Theme.fgSurfaceVariant; size: 12; leftPadding: 4 }
    Slider {
        width: parent.width
        cp: Theme.volumeIcon(Audio.volume, Audio.muted)
        value: Math.min(1, Audio.volume)
        muted: Audio.muted
        onMoved: v => Audio.setVolume(v)
        onIconClicked: Audio.toggleMute()
    }
    Label { text: "Microphone"; color: Theme.fgSurfaceVariant; size: 12; leftPadding: 4; topPadding: 4 }
    Slider {
        width: parent.width
        cp: Audio.micMuted ? Theme.ic.micOff : Theme.ic.mic
        value: Math.min(1, Audio.micVolume)
        muted: Audio.micMuted
        onMoved: v => Audio.setMic(v)
        onIconClicked: Audio.toggleMic()
    }
    Label { visible: Power.hasBacklight; text: "Brightness"; color: Theme.fgSurfaceVariant; size: 12; leftPadding: 4; topPadding: 4 }
    Slider {
        visible: Power.hasBacklight
        width: parent.width
        cp: Theme.ic.brightness
        value: Power.brightness
        onMoved: v => Power.setBrightness(v)
    }

    // per-app volume
    Label { visible: Audio.apps.length > 0; text: "Apps"; color: Theme.fgSurfaceVariant; size: 12; leftPadding: 4; topPadding: 6 }
    Repeater {
        model: Audio.apps
        delegate: Column {
            id: app
            required property var modelData
            width: parent ? parent.width : 300
            spacing: 2
            Row {
                spacing: 7
                leftPadding: 6
                IconImage {
                    anchors.verticalCenter: parent.verticalCenter
                    implicitSize: 16
                    source: Quickshell.iconPath(Audio.appIcon(app.modelData), "audio-x-generic")
                    asynchronous: true
                }
                Label {
                    anchors.verticalCenter: parent.verticalCenter
                    width: app.width - 40
                    text: Audio.appName(app.modelData) + (Audio.prop(app.modelData, "media.name") && Audio.prop(app.modelData, "media.name") !== Audio.appName(app.modelData) ? "  ·  " + Audio.prop(app.modelData, "media.name") : "")
                    color: Theme.fgSurface
                    size: 12
                }
            }
            Slider {
                width: parent.width
                cp: Theme.volumeIcon(app.modelData.audio ? app.modelData.audio.volume : 0, app.modelData.audio ? app.modelData.audio.muted : false)
                value: app.modelData.audio ? Math.min(1, app.modelData.audio.volume) : 0
                muted: app.modelData.audio ? app.modelData.audio.muted : false
                onMoved: v => Audio.setAppVolume(app.modelData, v)
                onIconClicked: Audio.toggleAppMute(app.modelData)
            }
        }
    }

    Label { visible: Audio.sinks.length > 1; text: "Play sound on"; color: Theme.fgSurfaceVariant; size: 12; leftPadding: 4; topPadding: 6 }
    Repeater {
        model: Audio.sinks.length > 1 ? Audio.sinks : []
        delegate: PanelRow {
            required property var modelData
            width: parent ? parent.width : 300
            cp: (modelData.description || "").toLowerCase().indexOf("head") >= 0 ? Theme.ic.headphones : Theme.ic.speaker
            title: modelData.description || modelData.nickname || modelData.name
            active: Audio.sink === modelData
            onClicked: Audio.useSink(modelData)
        }
    }

    PanelRow {
        width: parent.width
        cp: Theme.ic.cog
        title: "Sound settings"
        onClicked: { Shell.closeAll(); Shell.run(["pavucontrol"]); }
    }
}
