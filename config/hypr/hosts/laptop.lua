-- ╭──────────────────────────────────────────────╮
-- │  HOST: Laptop (Intel CPU, integrated GPU)     │
-- │  Built-in screen: 1920x1080                   │
-- ╰──────────────────────────────────────────────╯

-- Built-in panel. Set scale to 1.25 if text feels too small.
hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1 })
-- Any external screen you plug in goes to the right
hl.monitor({ output = "", mode = "preferred", position = "auto-right", scale = 1 })

-- Intel integrated graphics: VA-API (Broadwell and newer use iHD)
hl.env("LIBVA_DRIVER_NAME", "iHD")

-- Touchpad gestures: 3 fingers left/right = switch workspace
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

HYPRISLAND_HOST = "laptop"
