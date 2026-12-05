pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Reads ~/.cache/hyprisland/updates.json, written by scripts/updates.sh (systemd user timer).
// The shell never runs pacman itself.
Singleton {
    id: u
    readonly property string script: Quickshell.env("HOME") + "/.config/hypr/scripts/updates.sh"
    property int count: 0
    property int repoCount: 0
    property int aurCount: 0
    property int importantNews: 0
    property bool stale: false
    property int checkedAt: 0
    property var news: []
    readonly property string firstImportant: {
        for (const n of news) if (n.important && n.unread) return n.title;
        return "";
    }

    function run() { Quickshell.execDetached([script, "run"]); }
    function openNews() { Quickshell.execDetached([script, "news"]); }
    function dismiss() { Quickshell.execDetached([script, "dismiss"]); }
    function checkNow() { Quickshell.execDetached([script, "check"]); }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/hyprisland/updates.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                const d = JSON.parse(text());
                u.repoCount = (d.repo || []).length;
                u.aurCount = (d.aur || []).length;
                u.count = d.count || (u.repoCount + u.aurCount);
                u.importantNews = d.importantNews || 0;
                u.stale = !!d.stale;
                u.checkedAt = d.checkedAt || 0;
                u.news = d.news || [];
            } catch (e) {}
        }
    }
}
