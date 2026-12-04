pragma Singleton

import QtQuick
import Quickshell
import qs.services
import Quickshell.Services.Mpris

// The "current" media player: the one playing, else the first one.
Singleton {
    id: m

    readonly property var player: {
        const ps = Mpris.players.values;
        let first = null;
        for (let i = 0; i < ps.length; i++) {
            if (ps[i].isPlaying) return ps[i];
            if (first === null) first = ps[i];
        }
        return first;
    }
    readonly property bool has: player !== null
    readonly property bool playing: player !== null && player.isPlaying
    readonly property string title: player ? (player.trackTitle || "") : ""
    readonly property string artist: player ? (player.trackArtist || "") : ""
    readonly property string art: player ? (player.trackArtUrl || "") : ""
    readonly property real progress: (player && player.length > 0) ? Math.min(1, player.position / player.length) : 0

    // MPRIS only reports position when asked
    property bool tracking: false
    Timer {
        interval: 1000
        repeat: true
        running: m.tracking && m.playing
        onTriggered: if (m.player) m.player.positionChanged()
    }

    function toggle() { if (player && player.canTogglePlaying) player.togglePlaying(); }
    function next() { if (player && player.canGoNext) player.next(); }
    function prev() { if (player && player.canGoPrevious) player.previous(); }
    function seek(frac) { if (player && player.canSeek && player.length > 0) player.position = frac * player.length; }

    function fmt(sec) {
        if (!sec || sec < 0 || !isFinite(sec)) return "0:00";
        const s = Math.floor(sec % 60);
        return Math.floor(sec / 60) + ":" + (s < 10 ? "0" : "") + s;
    }
}
