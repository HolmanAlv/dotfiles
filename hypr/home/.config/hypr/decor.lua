-- decor.lua: hyprbars title bars on floating windows and the shake-to-find cursor (plugins built by hypr/bin/build-hypr-plugins.sh).
-- Without a .so (e.g. after a Hyprland update) the plugin is simply not loaded.
local libdir = (os.getenv("HOME") or "") .. "/.local/lib/hypr-plugins/"
local function exists(path)
    local fh = io.open(path, "r")
    if fh then fh:close() end
    return fh ~= nil
end

-- Shake to find: only `shake` is on; the tilt/rotate/stretch cursor modes stay off (mode = none).
if exists(libdir .. "dynamic-cursors.so") then
    hl.plugin.load(libdir .. "dynamic-cursors.so")
    if hl.plugin.dynamic_cursors then
        hl.config({ plugin = { dynamic_cursors = { enabled = true, mode = "none", shake = { enabled = true } } } })
    end
end

local so = libdir .. "hyprbars.so"
if not exists(so) then return end

hl.plugin.load(so)

local toggle_max = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']]

hl.config({
    plugin = {
        hyprbars = {
            bar_height                = 24,
            bar_color                 = "rgb(12141b)",
            ["col.text"]              = "rgb(6b7080)",
            bar_text_font             = "Chakra Petch",
            bar_text_size             = 10,
            bar_text_weight           = "semibold",
            bar_text_align            = "left",
            bar_part_of_window        = true,
            bar_precedence_over_border = true, -- without it the bar sits outside the border and loses the chamfer
            bar_padding               = 14,
            bar_button_padding        = 6,
            on_double_click           = toggle_max,
        },
    },
})

hl.plugin.hyprbars.add_button({ bg_color = "rgb(e0262b)", fg_color = "rgb(0a0a0a)", size = 11, icon = "", action = [[hyprctl dispatch 'hl.dsp.window.close()']] })
hl.plugin.hyprbars.add_button({ bg_color = "rgb(3a3f50)", fg_color = "rgb(0a0a0a)", size = 11, icon = "", action = toggle_max })

-- No bar: tiled windows (real fullscreen hides the bar by itself; do not match fullscreen: it also catches maximized) and apps that draw their own frame (browsers, Discord, Steam, games, Unity).
hl.window_rule({ name = "hyprbars-no-bar-tiled", match = { float = false }, ["hyprbars:no_bar"] = true })
-- Games that declare the game content type never get a bar, even when floating.
hl.window_rule({ name = "hyprbars-no-bar-game", match = { content = "game" }, ["hyprbars:no_bar"] = true })
-- ponytail: native games that do not declare the content type are only covered by the class list below; add classes as found.
hl.window_rule({
    name  = "hyprbars-no-bar-apps",
    match = { class = "^(brave-browser|brave-origin|google-chrome|Google-chrome|zen|discord|steam|steam_app_.*|gamescope|Unity|unityhub|.*\\.exe)$" },
    ["hyprbars:no_bar"] = true,
})

-- Focused windows: brighter bar and title (needs a `focus` match key; see task-6 report).
hl.window_rule({ name = "hyprbars-focused", match = { focus = true }, ["hyprbars:bar_color"] = "rgb(1d0a0c)", ["hyprbars:title_color"] = "rgb(e0262b)" })   -- Kaneda red title (spec 5.3)
