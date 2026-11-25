-- workspaces.lua: WS 1-2 always floating, WS 3-4 always tiling (stock dwindle),
-- WS 5+ (the Sunshine virtual screens get these) floating too.
-- Super+T still toggles one window. Window rules only apply on open, so moves are handled here too.
-- Super+Alt+T tiles a whole floating workspace; pressing it again floats every window back where it was.

local saved = {} -- [workspace id] = { [window address] = { x, y, w, h } } while that workspace is tiled by Super+Alt+T

local function floating_ws(id) return (id <= 2 or id >= 5) and not saved[id] end

for i = 1, 4 do
    hl.workspace_rule({ workspace = tostring(i), persistent = true })
end

local function apply(w, ws)
    if not (w and ws and ws.id) or ws.special then return end
    if floating_ws(ws.id) then
        if not w.floating then hl.dispatch(hl.dsp.window.float({ action = "set", window = w })) end
    elseif w.floating and ws.id >= 3 and ws.id <= 4 then
        hl.dispatch(hl.dsp.window.float({ action = "unset", window = w }))
    end
end

-- New windows: only float on floating workspaces (dialogs keep Hyprland's own floating rules elsewhere)
hl.on("window.open", function(w)
    local ws = w and w.workspace
    if ws and ws.id and not ws.special and floating_ws(ws.id) and not w.floating then
        hl.dispatch(hl.dsp.window.float({ action = "set", window = w }))
    end
end)

hl.on("window.move_to_workspace", apply)

-- Super+Alt+T (also: hyprctl eval 'workspace_tiling_toggle()')
local function xy(v) return v.x or v[1], v.y or v[2] end
function workspace_tiling_toggle()
    local ws = hl.get_active_workspace()
    if not ws or ws.special then return end
    local id = ws.id
    if saved[id] then
        local geo = saved[id]
        saved[id] = nil
        for _, w in ipairs(hl.get_workspace_windows(id)) do
            if not w.floating then hl.dispatch(hl.dsp.window.float({ action = "set", window = w })) end
            local g = geo[w.address]
            if g then
                hl.dispatch(hl.dsp.window.resize({ x = g[3], y = g[4], window = w }))
                hl.dispatch(hl.dsp.window.move({ x = g[1], y = g[2], window = w }))
            end
        end
    elseif floating_ws(id) then
        local geo = {}
        saved[id] = geo -- set first, so the move/float hooks above leave these windows tiled
        for _, w in ipairs(hl.get_workspace_windows(id)) do
            if w.floating then
                local x, y = xy(w.at)
                local sw, sh = xy(w.size)
                geo[w.address] = { x, y, sw, sh }
                hl.dispatch(hl.dsp.window.float({ action = "unset", window = w }))
            end
        end
    end
end
hl.bind("SUPER + ALT + T", workspace_tiling_toggle)

-- When a Sunshine virtual screen goes away, Hyprland hands its workspace (5+) to the main monitor, where the bar and
-- the workspace keys (1-4) can't reach it. Move those windows to WS 1 and put the main monitor back on WS 1.
local function rescue_orphans()
    for _, ws in ipairs(hl.get_workspaces()) do
        local m = ws.monitor
        if ws.id and ws.id >= 5 and not ws.special and m and not m.name:find("^Virtual%-") then
            for _, w in ipairs(hl.get_workspace_windows(ws.id)) do
                hl.dispatch(hl.dsp.window.move({ workspace = 1, follow = false, window = w }))
            end
            local active = hl.get_active_workspace(m.name)
            if active and active.id == ws.id then hl.dispatch(hl.dsp.focus({ workspace = 1 })) end
        end
    end
end
-- Deferred: the workspaces are moved to the remaining monitor after the event.
hl.on("monitor.removed", function() hl.timer(rescue_orphans, { timeout = 300, type = "oneshot" }) end)
hl.timer(rescue_orphans, { timeout = 300, type = "oneshot" }) -- also on config load/reload
