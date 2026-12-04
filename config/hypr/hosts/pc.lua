-- ╭──────────────────────────────────────────────╮
-- │  HOST: Desktop PC (AMD CPU, integrated GPU)   │
-- │  Monitor 1: 2560x1440 (main)                  │
-- │  Monitor 2: small ~768p/720p (side)           │
-- ╰──────────────────────────────────────────────╯
-- Run `hyprctl monitors` to see your real output names (DP-1, HDMI-A-1 ...)
-- and put them below. Until you do, the catch-all line keeps everything working.

local MAIN = "DP-1"        -- 1440p monitor  ← change me
local SIDE = "HDMI-A-1"    -- small monitor  ← change me

-- Main 1440p: highest refresh rate, at 0x0
hl.monitor({ output = MAIN, mode = "highrr", position = "0x0", scale = 1 })
-- Side monitor to the right of the main one (use "auto-left" if it is on your left)
hl.monitor({ output = SIDE, mode = "preferred", position = "auto-right", scale = 1 })
-- Catch-all for anything else you plug in
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })

-- Workspaces 1-6 on the big screen, 7-10 on the small one
for i = 1, 10 do
    hl.workspace_rule({
        workspace = tostring(i),
        monitor = (i <= 6) and MAIN or SIDE,
        default = (i == 1 or i == 7),
    })
end

-- AMD integrated graphics: VA-API video decode/encode (screen recorder, browsers)
hl.env("LIBVA_DRIVER_NAME", "radeonsi")

-- Desktop: no battery, no backlight, no touchpad
HYPRISLAND_HOST = "pc"
