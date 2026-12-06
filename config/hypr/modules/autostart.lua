-- Autostart: runs once when Hyprland starts (not on reload)

local S = os.getenv("HOME") .. "/.config/hypr/scripts/"

hl.on("hyprland.start", function()
    -- Let portals, polkit and systemd services see the Wayland session
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    hl.exec_cmd("systemctl --user start hyprpolkitagent")

    -- Starts the wallpaper daemon (awww) and restores the last wallpaper + theme
    hl.exec_cmd(S .. "wallpaper.sh restore")

    -- Bar + dynamic island + panels + notifications (all one Quickshell config), idle/lock
    hl.exec_cmd("sh -c 'mkdir -p ~/.cache/hyprisland; exec qs -c island >~/.cache/hyprisland/shell.log 2>&1'")
    hl.exec_cmd("hypridle")

    -- Clipboard history (text + images)
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")


    -- Phone link (KDE Connect): Android notifications, calls, battery and file sharing
    hl.exec_cmd("sh -c 'for d in /usr/lib/kdeconnectd /usr/libexec/kdeconnectd \"$(command -v kdeconnectd)\"; do [ -x \"$d\" ] && exec \"$d\"; done'")

    -- Saves open apps every minute; offers to reopen them after a crash / power cut
    hl.exec_cmd(S .. "session.py start")
end)
