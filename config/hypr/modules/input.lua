-- Keyboard, mouse, touchpad

local ok, err = pcall(hl.config, {
    input = {
        kb_layout = "us",
        -- kb_layout = "us,np",            -- add Nepali layout
        -- kb_options = "grp:alt_shift_toggle",
        follow_mouse = 1,
        sensitivity = 0,
        accel_profile = "flat",
        repeat_rate = 40,
        repeat_delay = 280,
        numlock_by_default = true,
        touchpad = {
            natural_scroll = true,
            tap_to_click = true,
            disable_while_typing = true,
            scroll_factor = 0.6,
        },
    },
})
if not ok then
    hl.notification.create({ text = "input.lua: " .. tostring(err), duration = 6000, icon = "warning" })
end
