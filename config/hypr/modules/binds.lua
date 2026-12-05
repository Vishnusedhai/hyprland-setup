-- Keybinds
-- Format: bind("KEYS", dispatcher, "Description shown in the Super+/ cheatsheet", opts)
-- Keep every bind on ONE line so the cheatsheet can read it.

local S = os.getenv("HOME") .. "/.config/hypr/scripts/"
local ISLAND = "qs -c island ipc call island "
local exec = hl.dsp.exec_cmd

local function bind(keys, dsp, _desc, opts)
    local ok, err = pcall(hl.bind, keys, dsp, opts)
    if not ok then
        hl.notification.create({ text = "binds.lua: " .. keys .. ": " .. tostring(err), duration = 6000, icon = "warning" })
    end
end

-- ── Apps ─────────────────────────────────────────────────────
bind("SUPER + Return",         exec("kitty"),                              "Terminal (kitty)")
bind("SUPER + SHIFT + Return", exec("ghostty"),                            "Terminal (Ghostty)")
bind("SUPER + E",              exec("thunar"),                             "File manager")
bind("SUPER + B",              exec("${BROWSER:-firefox}"),               "Web browser")
bind("SUPER + Space",          exec(S .. "launcher.sh"),                   "Search: apps, files (/), math (=), commands (>)")
bind("SUPER + R",              exec(S .. "launcher.sh run"),               "Run command")
bind("SUPER + V",              exec(S .. "clipboard.sh"),                  "Clipboard history (with images)")
bind("SUPER + period",         exec(S .. "emoji.sh"),                      "Emoji picker")
bind("SUPER + C",              exec(S .. "colorpick.sh"),                  "Color picker (copies hex, keeps history)")
bind("SUPER + SHIFT + C",      exec(S .. "launcher.sh colors"),            "Picked colors history")
bind("SUPER + slash",          exec(S .. "keybinds.sh"),                   "Show this cheatsheet")

-- ── Overview, window switcher, scratchpads ─────────────────
bind("SUPER + Tab",            exec(ISLAND .. "overview"),                 "Overview: all workspaces and windows")
bind("ALT + Tab",              hl.dsp.global("quickshell:altTab"),         "Switch windows (hold Alt, tap Tab)")
bind("ALT + SHIFT + Tab",      hl.dsp.global("quickshell:altTabPrev"),     "Switch windows backwards")

-- Drop-down terminal / notes: first press opens them, then they slide in and out
local function scratchpad(name, class, cmd)
    return function()
        for _, w in ipairs(hl.get_windows()) do
            if w.class == class then
                hl.dispatch(hl.dsp.workspace.toggle_special(name))
                return
            end
        end
        hl.dispatch(hl.dsp.exec_cmd(cmd))
    end
end
bind("SUPER + grave",          scratchpad("term", "hyprisland-term", "kitty --class hyprisland-term"), "Drop-down terminal")
bind("SUPER + O",              scratchpad("notes", "hyprisland-notes", S .. "notes.sh"),               "Notes scratchpad")

-- ── Tools ───────────────────────────────────────────────────
bind("SUPER + SHIFT + X",      exec(S .. "ocr.sh"),                        "Copy text from the screen (OCR)")
bind("SUPER + ALT + X",        exec(S .. "ocr.sh --translate"),            "Copy + translate text from the screen")
bind("SUPER + ALT + T",        exec(ISLAND .. "launcher 't '"),            "Start a timer (type 10m, 1:30 …)")
bind("SUPER + CTRL + T",       exec(ISLAND .. "pomodoro"),                 "Pomodoro (25 min focus, 5 min break)")

-- ── Look & theme ────────────────────────────────────────────
bind("SUPER + W",              exec(S .. "wallpaper.sh"),                  "Wallpaper chooser")
bind("SUPER + SHIFT + W",      exec(S .. "wallpaper.sh random"),           "Random wallpaper")
bind("SUPER + ALT + W",        exec(S .. "wallpaper.sh next"),             "Next wallpaper")
bind("SUPER + CTRL + W",       exec(S .. "wallpaper.sh themes"),           "Theme chooser")
bind("SUPER + SHIFT + T",      exec(S .. "theme.sh toggle-mode"),          "Toggle light / dark theme")
bind("SUPER + SHIFT + F",      exec(S .. "fonts.sh"),                      "Font chooser")
bind("SUPER + G",              exec(S .. "gamemode.sh"),                   "Game mode (no blur/animations)")
bind("SUPER + ALT + N",        exec(S .. "nightlight.sh"),                 "Night light on/off")
bind("SUPER + SHIFT + B",      exec(S .. "restart-ui.sh"),                 "Restart the shell (bar + island)")

-- ── Island & notifications ─────────────────────────────────
bind("SUPER + A",              exec(ISLAND .. "toggleCenter"),             "Control center (island)")
bind("SUPER + N",              exec(ISLAND .. "notifications"),            "Notifications (island)")
bind("SUPER + I",              exec(ISLAND .. "system"),                   "System monitor + calendar (island)")
bind("SUPER + SHIFT + N",      exec(ISLAND .. "toggleDnd"),                "Do not disturb on/off")
bind("SUPER + CTRL + N",       exec(ISLAND .. "clearAll"),                 "Clear all notifications")

-- ── Screenshots & recording ─────────────────────────────────
bind("Print",                  exec(S .. "screenshot.sh area"),            "Screenshot area → clipboard")
bind("SHIFT + Print",          exec(S .. "screenshot.sh screen"),          "Screenshot screen → clipboard")
bind("SUPER + Print",          exec(S .. "screenshot.sh window"),          "Screenshot window → clipboard")
bind("SUPER + SHIFT + A",      exec(S .. "screenshot.sh edit"),            "Screenshot area + annotate")
bind("SUPER + SHIFT + R",      exec(S .. "record.sh region"),              "Record region (again = stop)")
bind("SUPER + ALT + R",        exec(S .. "record.sh screen"),              "Record screen (again = stop)")

-- ── Session ─────────────────────────────────────────────────
bind("SUPER + L",              exec(S .. "lock.sh"),                       "Lock screen")
bind("SUPER + Escape",         exec(S .. "powermenu.sh"),                  "Power menu")
bind("CTRL + ALT + Delete",    exec(S .. "powermenu.sh"),                  "Power menu")

-- ── Windows ─────────────────────────────────────────────────
bind("SUPER + Q",              hl.dsp.window.close(),                                           "Close window")
bind("SUPER + F",              hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), "Fullscreen")
bind("SUPER + M",              hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" }),  "Maximize")
bind("SUPER + T",              hl.dsp.window.float({ action = "toggle" }),                      "Float / tile")
bind("SUPER + P",              hl.dsp.window.pseudo(),                                          "Pseudo-tile")
bind("SUPER + J",              hl.dsp.layout("togglesplit"),                                    "Flip split direction")

bind("SUPER + left",           hl.dsp.focus({ direction = "left" }),        "Focus left")
bind("SUPER + right",          hl.dsp.focus({ direction = "right" }),       "Focus right")
bind("SUPER + up",             hl.dsp.focus({ direction = "up" }),          "Focus up")
bind("SUPER + down",           hl.dsp.focus({ direction = "down" }),        "Focus down")
bind("SUPER + SHIFT + left",   hl.dsp.window.move({ direction = "left" }),  "Move window left")
bind("SUPER + SHIFT + right",  hl.dsp.window.move({ direction = "right" }), "Move window right")
bind("SUPER + SHIFT + up",     hl.dsp.window.move({ direction = "up" }),    "Move window up")
bind("SUPER + SHIFT + down",   hl.dsp.window.move({ direction = "down" }),  "Move window down")
bind("SUPER + CTRL + left",    hl.dsp.window.resize({ x = -40, y = 0 }),    "Shrink width",  { repeating = true })
bind("SUPER + CTRL + right",   hl.dsp.window.resize({ x = 40, y = 0 }),     "Grow width",    { repeating = true })
bind("SUPER + CTRL + up",      hl.dsp.window.resize({ x = 0, y = -40 }),    "Shrink height", { repeating = true })
bind("SUPER + CTRL + down",    hl.dsp.window.resize({ x = 0, y = 40 }),     "Grow height",   { repeating = true })

bind("SUPER + mouse:272",      hl.dsp.window.drag(),   "Drag window (hold Super + left mouse)",   { mouse = true })
bind("SUPER + mouse:273",      hl.dsp.window.resize(), "Resize window (hold Super + right mouse)", { mouse = true })

-- ── Workspaces ──────────────────────────────────────────────
-- @cheat SUPER + 1…0 | Go to workspace 1-10
-- @cheat SUPER + SHIFT + 1…0 | Move window to workspace 1-10
for i = 1, 10 do
    local key = tostring(i % 10)
    pcall(hl.bind, "SUPER + " .. key, hl.dsp.focus({ workspace = tostring(i) }))
    pcall(hl.bind, "SUPER + SHIFT + " .. key, hl.dsp.window.move({ workspace = tostring(i) }))
end
bind("SUPER + bracketright",   hl.dsp.focus({ workspace = "e+1" }),         "Next workspace")
bind("SUPER + bracketleft",    hl.dsp.focus({ workspace = "e-1" }),         "Previous workspace")
bind("SUPER + SHIFT + Tab",    hl.dsp.focus({ workspace = "previous" }),    "Back to the last workspace")
bind("SUPER + mouse_down",     hl.dsp.focus({ workspace = "e+1" }),         "Next workspace (scroll)")
bind("SUPER + mouse_up",       hl.dsp.focus({ workspace = "e-1" }),         "Previous workspace (scroll)")
bind("SUPER + S",              hl.dsp.workspace.toggle_special("magic"),    "Scratchpad show/hide")
bind("SUPER + SHIFT + S",      hl.dsp.window.move({ workspace = "special:magic" }), "Send window to scratchpad")
bind("SUPER + ALT + left",     hl.dsp.focus({ monitor = "l" }),             "Focus monitor left")
bind("SUPER + ALT + right",    hl.dsp.focus({ monitor = "r" }),             "Focus monitor right")

-- ── Media & hardware keys (work on the lock screen too) ────
bind("XF86AudioRaiseVolume",   exec(S .. "volume.sh up"),       "Volume up",   { locked = true, repeating = true })
bind("XF86AudioLowerVolume",   exec(S .. "volume.sh down"),     "Volume down", { locked = true, repeating = true })
bind("XF86AudioMute",          exec(S .. "volume.sh mute"),     "Mute",        { locked = true })
bind("XF86AudioMicMute",       exec(S .. "volume.sh mic"),      "Mute mic",    { locked = true })
bind("XF86MonBrightnessUp",    exec(S .. "brightness.sh up"),   "Brightness up",   { locked = true, repeating = true })
bind("XF86MonBrightnessDown",  exec(S .. "brightness.sh down"), "Brightness down", { locked = true, repeating = true })
bind("XF86KbdBrightnessUp",    exec(S .. "kbd-light.sh up"),     "Keyboard light up",   { locked = true, repeating = true })
bind("XF86KbdBrightnessDown",  exec(S .. "kbd-light.sh down"),   "Keyboard light down", { locked = true, repeating = true })
bind("XF86KbdLightOnOff",      exec(S .. "kbd-light.sh cycle"),  "Keyboard light on/off", { locked = true })
bind("XF86AudioPlay",          exec("playerctl play-pause"),    "Play / pause",    { locked = true })
bind("XF86AudioPause",         exec("playerctl play-pause"),    "Play / pause",    { locked = true })
bind("XF86AudioNext",          exec("playerctl next"),          "Next track",      { locked = true })
bind("XF86AudioPrev",          exec("playerctl previous"),      "Previous track",  { locked = true })
-- Keyboards without media keys
bind("SUPER + ALT + Space",    exec("playerctl play-pause"),    "Play / pause")
bind("SUPER + ALT + period",   exec("playerctl next"),          "Next track")
bind("SUPER + ALT + comma",    exec("playerctl previous"),      "Previous track")
