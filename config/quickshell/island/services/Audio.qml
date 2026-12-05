pragma Singleton

import QtQuick
import Quickshell
import qs.services
import Quickshell.Services.Pipewire

// Speakers + microphone (PipeWire).
Singleton {
    id: a

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [a.sink, a.source].filter(x => x) }

    readonly property real volume: (sink && sink.audio) ? sink.audio.volume : 0
    readonly property bool muted: (sink && sink.audio) ? sink.audio.muted : false
    readonly property real micVolume: (source && source.audio) ? source.audio.volume : 0
    readonly property bool micMuted: (source && source.audio) ? source.audio.muted : false

    // Real output devices (not app streams)
    readonly property var sinks: Pipewire.nodes.values.filter(n => n.isSink && !n.isStream)
    PwObjectTracker { objects: a.sinks }

    // Apps playing sound right now (per-app mixer). Our own UI sounds and screen-share
    // streams are left out.
    readonly property var apps: Pipewire.nodes.values.filter(n => n.isStream && n.isSink && n.audio
        && n.name !== "hyprisland-sfx" && !/xdpw-stream|xdph-streaming|cava|peak detect/i.test(n.name || ""))
    PwObjectTracker { objects: a.apps }
    function prop(n, k) { return n && n.properties ? n.properties[k] || "" : ""; }
    function appName(n) { return prop(n, "application.name") || n.description || n.nickname || n.name || "App"; }
    function appIcon(n) { return prop(n, "application.icon-name") || prop(n, "application.process.binary") || appName(n).toLowerCase(); }
    function setAppVolume(n, v) { if (n && n.audio) { n.audio.muted = false; n.audio.volume = Math.max(0, Math.min(1.5, v)); } }
    function toggleAppMute(n) { if (n && n.audio) n.audio.muted = !n.audio.muted; }

    function setVolume(v) {
        if (!sink || !sink.audio) return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1.5, v));
    }
    function toggleMute() { if (sink && sink.audio) sink.audio.muted = !sink.audio.muted; }
    function setMic(v) { if (source && source.audio) { source.audio.muted = false; source.audio.volume = Math.max(0, Math.min(1.5, v)); } }
    function toggleMic() { if (source && source.audio) source.audio.muted = !source.audio.muted; }
    function useSink(node) { Pipewire.preferredDefaultAudioSink = node; }

    // Volume changes light up the island (after startup)
    onVolumeChanged: Shell.flash("volume", volume, muted)
    onMutedChanged: Shell.flash("volume", volume, muted)
    onMicMutedChanged: Shell.flash("mic", micMuted ? 0 : 1, micMuted)
}
