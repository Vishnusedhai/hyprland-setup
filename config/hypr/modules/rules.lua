-- Window & layer rules

local function rule(t)
    local ok, err = pcall(hl.window_rule, t)
    if not ok then
        hl.notification.create({ text = "rules.lua: " .. tostring(err), duration = 6000, icon = "warning" })
    end
end

local function layer(t)
    local ok, err = pcall(hl.layer_rule, t)
    if not ok then
        hl.notification.create({ text = "rules.lua (layer): " .. tostring(err), duration = 6000, icon = "warning" })
    end
end

-- Small utility windows float in the middle
local floaters = {
    "^(pavucontrol|org.pulseaudio.pavucontrol)$",
    "^(nm-connection-editor)$",
    "^(blueman-manager|.blueman-manager-wrapped)$",
    "^(qt6ct|qt5ct|nwg-look)$",
    "^(com.gabm.satty)$",
    "^(file-roller|org.gnome.FileRoller)$",
    "^(hyprisland-float)$",          -- terminals opened by the bar (nmtui, btop ...)
    "^(xdg-desktop-portal-gtk)$",
}
for i, cls in ipairs(floaters) do
    rule({ name = "float-" .. i, match = { class = cls }, float = true, center = true })
end

-- Drop-down scratchpads (Super+` terminal, Super+O notes): float at the top, live on their own special workspace
rule({ name = "scratch-term",  match = { class = "^(hyprisland-term)$" },  float = true, workspace = "special:term",
       size = { "monitor_w * 0.72", "monitor_h * 0.55" }, move = { "monitor_w * 0.14", "monitor_h * 0.06" } })
rule({ name = "scratch-notes", match = { class = "^(hyprisland-notes)$" }, float = true, workspace = "special:notes",
       size = { "monitor_w * 0.46", "monitor_h * 0.70" }, move = { "monitor_w * 0.27", "monitor_h * 0.06" } })

-- File pickers and dialogs
rule({ name = "dialog-open",   match = { title = "^(Open File|Open Folder|Select a File|Choose Files?|Save As|Save File).*$" }, float = true, center = true })
rule({ name = "dialog-confirm", match = { title = "^(Confirm to replace files|File Operation Progress)$" }, float = true })

-- Picture-in-picture stays on top
rule({ name = "pip", match = { title = "^([Pp]icture[- ]?[Ii]n[- ]?[Pp]icture)$" }, float = true, pin = true })

-- Never let the screen sleep while something is fullscreen (videos, games)
rule({ name = "idle-fullscreen", match = { class = ".*" }, idle_inhibit = "fullscreen" })

-- Stop apps from maximizing themselves
rule({ name = "no-maximize", match = { class = ".*" }, suppress_event = "maximize" })

-- XWayland drag fix (from the official example)
rule({
    name = "fix-xwayland-drags",
    match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false },
    no_focus = true,
})

-- ── Glass exceptions: these stay fully opaque ──────────────
-- (the global see-through comes from decoration.active/inactive_opacity in look.lua)
local opaque = {
    -- terminals: they have their own transparent background, text stays crisp
    "^(kitty|com.mitchellh.ghostty|foot|Alacritty|org.wezfurlong.wezterm)$",
    -- browsers
    "^(firefox|librewolf|zen|zen-browser|chromium|google-chrome|brave-browser|vivaldi-stable|microsoft-edge)$",
    -- video, images, music
    "^(mpv|vlc|celluloid|io.github.celluloid_player.Celluloid|imv|org.gnome.Loupe|swayimg|feh|Spotify|spotify)$",
    -- creative / recording / office
    "^(gimp|Gimp|org.kde.krita|krita|org.kde.kdenlive|resolve|com.obsproject.Studio|obs|org.inkscape.Inkscape|blender|libreoffice.*|org.pwmt.zathura|org.gnome.Papers|com.github.xournalpp.xournalpp)$",
    -- games and launchers
    "^(steam|steam_app_.*|gamescope|lutris|heroic|com.heroicgameslauncher.hgl|net.lutris.Lutris|org.prismlauncher.PrismLauncher|Minecraft.*|osu!)$",
    -- meetings / screen sharing
    "^(zoom|discord|vesktop|WebCord)$",
}
for i, cls in ipairs(opaque) do
    rule({ name = "opaque-" .. i, match = { class = cls }, opaque = true })
end
-- Anything fullscreen is always solid
rule({ name = "opaque-fullscreen", match = { fullscreen = true }, opaque = true })

-- ── Layers (bar, island, panels, launcher) ──────────────────
-- ignore_alpha: only pixels more opaque than this get blur behind them (so shadows don't smear)
layer({ name = "blur-bar",        match = { namespace = "hyprisland-bar" },     blur = true, ignore_alpha = 0.4 })
layer({ name = "blur-popouts",    match = { namespace = "hyprisland-popouts" }, blur = true, ignore_alpha = 0.5 })
layer({ name = "blur-island",     match = { namespace = "^hyprisland$" },       blur = true, ignore_alpha = 0.45 })
layer({ name = "blur-style",      match = { namespace = "hyprisland-style" },   blur = true, ignore_alpha = 0.3 })
layer({ name = "blur-notify",     match = { namespace = "notifications" },      blur = true, ignore_alpha = 0.4 })
layer({ name = "blur-rofi",       match = { namespace = "rofi" },               blur = true, ignore_alpha = 0.3 })
layer({ name = "blur-launcher",   match = { namespace = "hyprisland-launcher" }, blur = true, ignore_alpha = 0.3 })
layer({ name = "blur-switcher",   match = { namespace = "hyprisland-switcher" }, blur = true, ignore_alpha = 0.3 })
-- the overview dims the whole screen at 42%, so the blur covers everything behind it
layer({ name = "blur-overview",   match = { namespace = "hyprisland-overview" }, blur = true, ignore_alpha = 0.2 })
-- The shell animates itself; stop Hyprland's layer slide from fighting it
layer({ name = "noanim-shell",    match = { namespace = "hyprisland.*" },       no_anim = true })
layer({ name = "noanim-select",   match = { namespace = "selection" },          no_anim = true })
