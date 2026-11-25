-- grain.lua: film grain screen shader, toggled with SUPER + ALT + G. Default off.
-- The shader is cleared while a window is fullscreen (mode 2) on the active workspace or the focused window is a game,
-- and restored when that ends. sync() recomputes the shader from the live state, so no event can leave it stuck on:
-- it runs on every related event plus a 1 s timer.
local home    = os.getenv("HOME") or ""
local shader  = home .. "/.config/hypr/shaders/grain.frag"
local state   = (os.getenv("XDG_RUNTIME_DIR") or "/tmp") .. "/hypr-grain-wanted" -- survives `hyprctl reload`, not a reboot

local function read_wanted()
    local f = io.open(state, "r")
    if not f then return false end
    f:close()
    return true
end

local wanted  = read_wanted()
local applied = nil -- what we last handed to Hyprland; nil forces the first apply

local function is_game(w)
    if not w then return false end
    local class = w.class or ""
    return w.content_type == "game" or class:match("^steam_app_") ~= nil or class == "gamescope" or class:match("%.exe$") ~= nil
end

local function blocked()
    local ws = hl.get_active_workspace()
    return (ws ~= nil and ws.has_fullscreen and ws.fullscreen_mode == 2) or is_game(hl.get_active_window())
end

local function sync()
    local want = wanted and not blocked()
    if want == applied then return end
    applied = want
    hl.config({ decoration = { screen_shader = want and shader or "" } })
end

function grain_toggle()
    wanted = not wanted
    if wanted then
        local f = io.open(state, "w")
        if f then f:close() end
    else
        os.remove(state)
    end
    sync()
end

for _, ev in ipairs({ "window.fullscreen", "window.active", "window.close", "window.destroy", "window.move_to_workspace", "workspace.active" }) do
    hl.on(ev, sync)
end
hl.timer(sync, { timeout = 1000, type = "repeat" })
sync()

hl.bind("SUPER + ALT + G", grain_toggle)
