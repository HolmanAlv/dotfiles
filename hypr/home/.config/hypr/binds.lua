-- binds.lua: XFCE shortcuts (dotfiles/xfce/xfce4-keyboard-shortcuts.xml) + the KDE extras that do not collide.
-- Table of every bind: ~/Desktop/hyprland-migration.md, section 4.

local function app(cmd) return hl.dsp.exec_cmd("uwsm app -- " .. cmd) end -- own systemd scope per app
local function sh(cmd) return hl.dsp.exec_cmd(cmd) end
local function bind(keys, list, action, opts)
    for _, k in ipairs(list) do hl.bind(k .. (keys ~= "" and (" + " .. keys) or ""), action, opts) end
end

-- Quickshell IPC with a fallback when qs is down (255), hung (timeout 124) or lacks the target ("Target not found.", rc 0).
local function qs_or(call, fallback)
    return sh(([[out=$(timeout 1 qs ipc call %s 2>&1) && [ -z "$out" ] || %s]]):format(call, fallback))
end
local launcher = qs_or("launcher toggle", "uwsm app -- rofi -show drun")
local power = qs_or("power toggle", "wlogout -n -P 0")

local WS_MAX = 4 -- fixed workspaces 1-4 (Ctrl+F5..F12 stay free for apps)

-- ── Apps and launcher ────────────────────────────────────────────────
hl.bind("SUPER + space", launcher)
hl.bind("ALT + F1", launcher)
hl.bind("ALT + F3", launcher)
hl.bind("CTRL + Escape", launcher)
hl.bind("ALT + F2", app("rofi -show run"))
hl.bind("SUPER + R", app("rofi -show run"))
hl.bind("CTRL + ALT + T", app("kitty"))
hl.bind("SUPER + E", app("dolphin"))
hl.bind("CTRL + ALT + F", app("dolphin"))
hl.bind("SUPER + W", app("brave-origin"))          -- default browser
hl.bind("ALT + W", app("zen-browser"))
hl.bind("CTRL + ALT + W", app("google-chrome-stable"))
hl.bind("SUPER + V", sh("cliphist list | rofi -dmenu -p clipboard | cliphist decode | wl-copy"))
hl.bind("SUPER + P", app("nwg-displays"))
hl.bind("XF86Display", app("nwg-displays"))
hl.bind("CTRL + SHIFT + Escape", app("plasma-systemmonitor"))

-- Screenshots → satty (annotate, Ctrl+C copies, Ctrl+S saves to ~/Pictures/Screenshots)
local shot_out = "--output-filename ~/Pictures/Screenshots/Screenshot_%Y%m%d_%H%M%S.png --copy-command wl-copy --early-exit"
hl.bind("Print", sh("mkdir -p ~/Pictures/Screenshots; grim -t ppm - | satty --filename - " .. shot_out))
hl.bind("SUPER + SHIFT + S", sh("mkdir -p ~/Pictures/Screenshots; g=$(slurp) || exit 0; grim -g \"$g\" -t ppm - | satty --filename - " .. shot_out))

-- ── Session and system ───────────────────────────────────────────────
hl.bind("CTRL + ALT + L", sh("loginctl lock-session"))   -- hypridle runs hyprlock
hl.bind("SUPER + L", sh("loginctl lock-session"))
hl.bind("XF86PowerOff", sh("loginctl lock-session"))     -- logind ignores the key (hyprland-power.conf)
hl.bind("CTRL + ALT + Delete", power)
hl.bind("SUPER + X", power)
hl.bind("CTRL + ALT + Escape", sh("hyprctl kill"))      -- click a window to kill it
hl.bind("SUPER + CTRL + Escape", sh("hyprctl kill"))
hl.bind("SUPER + B", sh([[p=$(powerprofilesctl get); case $p in performance) n=balanced;; balanced) n=power-saver;; *) n=performance;; esac; powerprofilesctl set $n && notify-send -a "Power profile" -i preferences-system-power "Power profile" "$n"]]))

hl.bind("XF86AudioRaiseVolume", sh("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", sh("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", sh("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", sh("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("SUPER + XF86AudioMute", sh("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioNext", sh("playerctl next"), { locked = true })
hl.bind("XF86AudioPrev", sh("playerctl previous"), { locked = true })
hl.bind("XF86AudioPlay", sh("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPause", sh("playerctl play-pause"), { locked = true })

-- Zoom (KDE Meta+= / Meta+- / Meta+0)
local function zoom(f)
    return function()
        local z = f and math.max(1, math.min(5, (hl.get_config("cursor.zoom_factor") or 1) * f)) or 1
        hl.config({ cursor = { zoom_factor = z } })
    end
end
hl.bind("SUPER + equal", zoom(1.25))
hl.bind("SUPER + minus", zoom(0.8))
hl.bind("SUPER + 0", zoom(nil))

-- ── Windows ──────────────────────────────────────────────────────────
hl.bind("ALT + F4", hl.dsp.window.close())
hl.bind("SUPER + Q", hl.dsp.window.close())

local function cycle(next)
    return function()
        hl.dispatch(hl.dsp.window.cycle_next({ next = next }))
        hl.dispatch(hl.dsp.window.bring_to_top())
    end
end
hl.bind("SUPER + Tab", cycle(true)) -- old path, always available

-- Alt+Tab → Quickshell switcher (Switcher.qml). Alt+Tab enters the "switcher" submap: Tab / Shift+Tab move,
-- releasing Alt (left or right) or Return commits, Escape cancels. If qs does not answer within 1 s
-- (not running, hung, switcher not loaded), the shell falls back to the old cycle_next + bring_to_top and leaves the
-- submap (nothing would commit or cancel it), so Alt+Tab never goes dead.
local function switcher(cmd, next)
    return sh(([[out=$(timeout 1 qs ipc call switcher %s 2>&1) && [ -z "$out" ] || { hyprctl dispatch 'hl.dsp.window.cycle_next({ next = %s })'; hyprctl dispatch 'hl.dsp.window.bring_to_top()'; hyprctl dispatch 'hl.dsp.submap("reset")'; }]])
        :format(cmd, tostring(next)))
end
local function switcher_open(cmd, next)
    return function()
        hl.dispatch(switcher(cmd, next))
        hl.dispatch(hl.dsp.submap("switcher"))
    end
end
local function switcher_end(cmd)
    return function()
        hl.dispatch(sh("timeout 1 qs ipc call switcher " .. cmd))
        hl.dispatch(hl.dsp.submap("reset"))
    end
end
hl.bind("ALT + Tab", switcher_open("next", true))
hl.bind("ALT + SHIFT + Tab", switcher_open("prev", false))
hl.define_submap("switcher", function()
    hl.bind("ALT + Tab", switcher("next", true))
    hl.bind("ALT + SHIFT + Tab", switcher("prev", false))
    -- ignore_mods: Alt may be released while Shift is still held
    hl.bind("Alt_L", switcher_end("commit"), { release = true, ignore_mods = true })
    hl.bind("Alt_R", switcher_end("commit"), { release = true, ignore_mods = true })
    hl.bind("Return", switcher_end("commit"), { ignore_mods = true })
    hl.bind("Escape", switcher_end("cancel"), { ignore_mods = true })
end)

hl.bind("SUPER + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind("ALT + F6", hl.dsp.window.pin({ action = "toggle" }))          -- all workspaces (floating only)
hl.bind("ALT + F9", hl.dsp.window.move({ workspace = "special:min", follow = false })) -- minimize
hl.bind("ALT + SHIFT + F9", hl.dsp.workspace.toggle_special("min"))    -- show minimized (until the dock exists)
hl.bind("ALT + F11", hl.dsp.window.fullscreen({ action = "toggle", mode = "fullscreen" }))
hl.bind("SHIFT + ALT + Prior", hl.dsp.window.alter_zorder({ mode = "top" }))
hl.bind("SHIFT + ALT + Next", hl.dsp.window.alter_zorder({ mode = "bottom" }))

-- Mouse: Super+drag (not Alt: Alt+LMB orbits in Unity's scene view)
hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
-- Mouse side buttons → Ctrl+V / Ctrl+C, as in Plasma (275 = back/side, 276 = forward/extra; check with wev)
hl.bind("mouse:275", hl.dsp.send_shortcut({ mods = "CTRL", key = "V" }))
hl.bind("mouse:276", hl.dsp.send_shortcut({ mods = "CTRL", key = "C" }))

-- Keyboard move / resize modes (XFCE Alt+F7 / Alt+F8): arrows, Enter or Esc to leave
hl.bind("ALT + F7", hl.dsp.submap("move"))
hl.define_submap("move", function()
    hl.bind("left", hl.dsp.window.move({ x = -40, y = 0, relative = true }), { repeating = true })
    hl.bind("right", hl.dsp.window.move({ x = 40, y = 0, relative = true }), { repeating = true })
    hl.bind("up", hl.dsp.window.move({ x = 0, y = -40, relative = true }), { repeating = true })
    hl.bind("down", hl.dsp.window.move({ x = 0, y = 40, relative = true }), { repeating = true })
    hl.bind("Return", hl.dsp.submap("reset"))
    hl.bind("Escape", hl.dsp.submap("reset"))
end)
hl.bind("ALT + F8", hl.dsp.submap("resize"))
hl.define_submap("resize", function()
    hl.bind("left", hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
    hl.bind("right", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })
    hl.bind("up", hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })
    hl.bind("down", hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })
    hl.bind("Return", hl.dsp.submap("reset"))
    hl.bind("Escape", hl.dsp.submap("reset"))
end)

-- Super+arrows / Super+PgUp,End,Home,PgDn (XFCE tile keys)
-- Floating window: snap to a half or a corner of the usable area. Tiled window: move it in that direction.
local GAP = 10
local function usable(m)
    local r = m.reserved
    local top, right, bottom, left = 0, 0, 0, 0
    if type(r) == "table" then
        top = r.top or r[1] or 0; right = r.right or r[2] or 0
        bottom = r.bottom or r[3] or 0; left = r.left or r[4] or 0
    end
    return m.x + left + GAP, m.y + top + GAP, m.width - left - right - 2 * GAP, m.height - top - bottom - 2 * GAP
end
local SNAP = { -- fractions of the usable area: x, y, w, h
    left = { 0, 0, 0.5, 1 }, right = { 0.5, 0, 0.5, 1 }, up = { 0, 0, 1, 0.5 }, down = { 0, 0.5, 1, 0.5 },
    up_left = { 0, 0, 0.5, 0.5 }, up_right = { 0.5, 0, 0.5, 0.5 },
    down_left = { 0, 0.5, 0.5, 0.5 }, down_right = { 0.5, 0.5, 0.5, 0.5 },
}
local function snap(where)
    return function()
        local w = hl.get_active_window()
        if not w then return end
        if not w.floating then
            if SNAP[where] and not where:find("_") then hl.dispatch(hl.dsp.window.move({ direction = where })) end
            return
        end
        local m = w.monitor or hl.get_active_monitor()
        local x, y, uw, uh = usable(m)
        local f = SNAP[where]
        local half = GAP / 2
        local nx, ny = x + uw * f[1], y + uh * f[2]
        local nw, nh = uw * f[3], uh * f[4]
        if f[1] > 0 then nx = nx + half end
        if f[2] > 0 then ny = ny + half end
        if f[3] < 1 then nw = nw - half end
        if f[4] < 1 then nh = nh - half end
        hl.dispatch(hl.dsp.window.resize({ x = math.floor(nw), y = math.floor(nh) }))
        hl.dispatch(hl.dsp.window.move({ x = math.floor(nx), y = math.floor(ny) }))
    end
end
hl.bind("SUPER + left", snap("left"))
hl.bind("SUPER + right", snap("right"))
hl.bind("SUPER + up", snap("up"))
hl.bind("SUPER + down", snap("down"))
hl.bind("SUPER + Prior", snap("up_left"))     -- PgUp
hl.bind("SUPER + End", snap("up_right"))
hl.bind("SUPER + Home", snap("down_left"))
hl.bind("SUPER + Next", snap("down_right"))   -- PgDn

-- Ex-`tiling` keys: focus / swap / main / resize
for key, dir in pairs({ H = "left", J = "down", K = "up", L = "right" }) do
    hl.bind("SUPER + ALT + " .. key, hl.dsp.focus({ direction = dir }))
    hl.bind("SUPER + ALT + SHIFT + " .. key, hl.dsp.window.swap({ direction = dir }))
end
hl.bind("SUPER + ALT + Return", hl.dsp.layout("movetoroot"))
hl.bind("SUPER + ALT + left", hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
hl.bind("SUPER + ALT + right", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })
hl.bind("SUPER + ALT + down", hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })
hl.bind("SUPER + ALT + up", function()
    local w = hl.get_active_window()
    if w and w.floating then
        hl.dispatch(hl.dsp.window.fullscreen({ action = "toggle", mode = "maximized" }))
    else
        hl.dispatch(hl.dsp.window.resize({ x = 0, y = -40, relative = true }))
    end
end, { repeating = true })

-- ── Workspaces (fixed 1-4) ───────────────────────────────────────────
local function ws_rel(delta)
    local ws = hl.get_active_workspace()
    local id = (ws and ws.id and ws.id > 0) and ws.id or 1
    return math.max(1, math.min(WS_MAX, id + delta))
end
local function go(delta) return function() hl.dispatch(hl.dsp.focus({ workspace = ws_rel(delta) })) end end
local function send(delta, follow)
    return function() hl.dispatch(hl.dsp.window.move({ workspace = ws_rel(delta), follow = follow })) end
end

for i = 1, WS_MAX do
    hl.bind("CTRL + F" .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("SUPER + F" .. i, hl.dsp.focus({ workspace = i }))
    hl.bind("CTRL + ALT + " .. i, hl.dsp.window.move({ workspace = i, follow = false }))
end
bind("left", { "CTRL + ALT", "SUPER + CTRL" }, go(-1))
bind("up", { "CTRL + ALT", "SUPER + CTRL" }, go(-1))
bind("right", { "CTRL + ALT", "SUPER + CTRL" }, go(1))
bind("down", { "CTRL + ALT", "SUPER + CTRL" }, go(1))
hl.bind("CTRL + ALT + Home", send(-1, false))
hl.bind("CTRL + ALT + End", send(1, false))
bind("left", { "CTRL + SHIFT + ALT", "SUPER + CTRL + SHIFT" }, send(-1, true))
bind("right", { "CTRL + SHIFT + ALT", "SUPER + CTRL + SHIFT" }, send(1, true))
hl.bind("SUPER + mouse_down", go(1))
hl.bind("SUPER + mouse_up", go(-1))

-- Discord (GlobalShortcuts portal, same keys as on Plasma; `hyprctl globalshortcuts` lists them while Discord runs).
-- ' is a dead key on US intl, so it is bound by keycode.
hl.bind("CTRL + ALT + code:48", hl.dsp.global("discord:discord-toggle-deafen"))
hl.bind("F10", hl.dsp.global("discord:discord-toggle-mute"))

-- Not bound yet (see the plan): Alt+F12 always on top, Alt+Space window menu, Ctrl+Alt+D / Super+D show desktop.
