import QtQuick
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
