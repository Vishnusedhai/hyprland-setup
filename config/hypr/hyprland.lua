-- ╭──────────────────────────────────────────────────────────────╮
-- │  hyprisland — Hyprland config (Lua, Hyprland 0.55+)           │
-- │  Edit the files in ./modules, not this one.                   │
-- │  Machine-specific things (monitors, GPU env) live in host.lua │
-- ╰──────────────────────────────────────────────────────────────╯

local home = os.getenv("HOME")
local cfg = (os.getenv("XDG_CONFIG_HOME") or (home .. "/.config")) .. "/hypr/"

-- Load a Lua file that returns a value, without crashing the whole config
-- when the file is missing or broken (dofile also skips require's cache,
-- so `hyprctl reload` always picks up freshly generated colors).
function hyprisland_load(rel, fallback)
    local ok, res = pcall(dofile, cfg .. rel)
    if ok and res ~= nil then return res end
    if not ok then
        hl.notification.create({ text = "hyprisland: failed to load " .. rel .. "\n" .. tostring(res), duration = 8000, icon = "warning" })
    end
    return fallback
end

-- Run a module. Each one is isolated so one mistake never kills the rest.
local function module(name)
    local ok, err = pcall(dofile, cfg .. "modules/" .. name .. ".lua")
    if not ok then
        hl.notification.create({ text = "hyprisland: error in modules/" .. name .. ".lua\n" .. tostring(err), duration = 10000, icon = "error" })
    end
end

-- Host first (monitors + hardware env), then everything else
local ok, err = pcall(dofile, cfg .. "host.lua")
if not ok then
    hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 1 })
end

module("env")
module("look")
module("input")
module("rules")
module("binds")
module("autostart")

-- Your own tweaks go here so updates never overwrite them
pcall(dofile, cfg .. "user.lua")
