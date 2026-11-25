# Akira rice (Hyprland migration, phase 4): design

Date: 2026-11-24. Machine: NITROCACHY (CachyOS, Hyprland 0.57.2 with Lua config, Quickshell 0.3.2).
Migration plan: `~/Desktop/hyprland-migration.md`. Dotfiles: this repo, `hypr/` (installed by `hypr/install.sh`).
Mockups (reference only, throwaway): `hypr/.superpowers/brainstorm/*/content/*.html`.

## 1. Intent

The computer should feel like a terminal inside a cyberpunk world, with the 1988 film *Akira* as the visual reference:
Kaneda's red, the dark red of the poster, the night lights of Neo-Tokyo. Dark theme. The HUD shapes come from the
user's "GB//13" references (chamfered panels, `//` separators, small spaced uppercase labels, Japanese text, big clock
with red seconds), but the result must read as *Akira*, not as a Cyberpunk 2077 clone.

The desktop stays clean: the HUD lives in the bar, dock, launcher, notifications, lock screen and on-demand panels.
There are no permanent widgets on the wallpaper (the user picked this explicitly: they work with many floating windows,
play games and use Unity).

## 2. Goals, non-goals, anti-goals

Goals
- One coherent look across bar, dock, launcher, notifications, tray, menus, lock screen, login screen, window frames,
  kitty and the KDE/GTK apps.
- Icons over text in the bar: status must be readable at a glance.
- The corner rule (section 4.3) applied exactly wherever we draw the surface ourselves.
- Every stage usable on its own; the desktop never stays broken between stages.

Non-goals
- Desktop widgets / conky-style panels on the wallpaper.
- Changing window animations, the cursor theme, keybinds (except the launcher and lock wiring below) or workspace logic.
- Polkit agent inside Quickshell (hyprpolkitagent stays).
- A volume/brightness OSD (not requested).
- Removing Plasma (phase 5).

Anti-goals (failure even if it technically works)
- Distraction while working in Unity or gaming: no animation loops, no blinking, nothing stealing focus, notifications
  never take keyboard focus.
- Windows-like or generic look; floating "island" bar segments (rejected explicitly).
- Noticeable RAM or CPU growth. Measure with `~/.local/bin/desktop-mem` (PSS, never RSS).
- A lock screen that can be bypassed or that dies together with the bar.
- Breaking what works today: dodge-windows dock, tray menus, Sunshine virtual screens (no bar/dock on `Virtual-*`
  outputs), notifications/launcher only on `HDMI-A-1`, 10 s notification timeout.

## 3. Constraints

- Hyprland 0.57.2, Lua config in `hypr/home/.config/hypr/` (`hyprland.lua`, `binds.lua`, `workspaces.lua`, `autostart.lua`).
- Quickshell 0.3.2 runs as `quickshell.service` (systemd user, `Type=dbus`, `BusName=org.kde.StatusNotifierWatcher`,
  `QT_QUICK_BACKEND=software` to avoid an NVIDIA GL context, ~78 MB PSS today). Everything must render with the
  software scene graph backend; verify any QtQuick feature used (Shapes, MultiEffect, ScreencopyView) works under it.
- Monitor: one 2560x1440@100 HDMI-A-1 on the NVIDIA GPU; scale 1. Sunshine virtual outputs `Virtual-Tablet` /
  `Virtual-Third` come and go; never start/stop a live `tablet-display@` or `third-display@` unit to test.
- `QT_QPA_PLATFORMTHEME=kde` (uwsm env), so Qt apps follow `kdeglobals`.
- Machine rules (`~/.claude/CLAUDE.md`): everything written into the system in English; root only through
  `pkexec bash <script>` with a log in `/var/log/`; snapper snapshot plus `*.bak-YYYYMMDD` backups before system
  changes; re-read a config right before editing it; verify after changing; do not commit the dotfiles unless asked.
- Hyprland plugins: `hyprpm` is not installed. Plugins are built from source against the installed headers.

## 4. Visual system

### 4.1 Palette

| Name | Hex | Use |
| --- | --- | --- |
| Asphalt | `#07080c` | deepest background |
| Panel | `#0d0f15` (bars/panels ~`#0b0c11` at 87-95 % alpha) | bar, panels, window bodies |
| Line | `#1d2130` / `#2a2f3e` | separators, inactive borders, empty meters |
| Streetlight | `#d9dce4` | main text |
| Dim | `#6b7080` | labels, secondary text |
| Kaneda | `#e0262b` | accent: active things, focused border, seconds, tabs, brackets |
| Poster | `#5c0709` (gradient `#2a0103` → `#da2228`) | bar left gradient, wallpaper |
| Neo-Tokyo | `#3fd0d8` | data: sensors, Japanese labels, links |
| Neon | `#c24a9c` | rare accent only |
| Searchlight | `#f0a040` | warnings (high load/temp, Caps Lock on, unread badge) |
| Tetsuo sky | `#5fa096` | OK / success, power-saver |

Sensors use Neo-Tokyo cyan, not vendor colors (user decision; supersedes the plan's "vendor colors" item).

### 4.2 Fonts

- **Chakra Petch** (OFL, Google Fonts): clock, titles, uppercase labels, window titles, tabs. Not installed and not in
  the repos: install per user into `~/.local/share/fonts` (or an AUR package if one exists) and keep the OFL license.
  Its digits are proportional: every clock digit sits in a fixed-width box so the clock never jitters.
- **JetBrains Mono / JetBrainsMono Nerd Font** (installed): numbers, values, terminal (kitty switches from Moralerspace).
- **Noto Sans CJK JP** (installed): Japanese text. Pin the JP variant explicitly (fontconfig picks HK otherwise and some
  kanji change shape).

### 4.3 The corner rule

Panels have all four corners chamfered at 45° by default. A corner stays square only when a red ornament occupies it:
1. a **title tab** (red block, its right edge cut at 45°, e.g. `NOTIF // DISCORD`) makes the top-left corner square;
2. **red corner brackets** ⌜ ⌟ always come in a diagonal pair (top-left + bottom-right, or the mirror pair), and those
   two corners are square.
Panels without ornaments have four cut corners. Implement this once as a reusable QML component (e.g. `CutPanel`) with
per-corner cut flags, optional tab text, optional bracket pair, border color and fill. Chamfer size ~12-14 px at 1440p.

### 4.4 Icons: "Corte" set

Custom line icons, 16x16 viewBox, stroke 1.5, square caps, miter joins, only straight lines and 45° angles. Used in
the bar, dock overlays, launcher, notifications, menus. Starting path data (from the approved mockup):

```
cpu   <rect x="4" y="4" width="8" height="8"/><rect x="6.5" y="6.5" width="3" height="3" fill="currentColor"/><path d="M6 1.5v2.5M10 1.5v2.5M6 12v2.5M10 12v2.5M1.5 6h2.5M1.5 10h2.5M12 6h2.5M12 10h2.5"/>
ram   <path d="M1.5 4.5h13v6h-13z"/><path d="M4 7h2M7 7h2M10 7h2" stroke-width="2"/><path d="M3.5 10.5v2.5M6.5 10.5v2.5M9.5 10.5v2.5M12.5 10.5v2.5"/>
gpu   <path d="M1.5 3v11M1.5 4.5h13v7h-13"/><path d="M6 6l4 4M10 6l-4 4"/><path d="M3.5 11.5v2h5v-2"/>
down  <path d="M8 1.5v10M4 7.5l4 4 4-4M2.5 14.5h11"/>
wifi  <path d="M1.5 7L8 2l6.5 5M4 9.5l4-3 4 3"/><rect x="6.8" y="11.3" width="2.4" height="2.4" fill="currentColor" stroke="none"/>
bt    <path d="M4.5 5l6.5 5.5-3 3V2.5l3 3-6.5 5.5"/>
vol   <path d="M1.5 6h3l4-3.5v11l-4-3.5h-3z"/><path d="M11 5.5l1.5 2.5-1.5 2.5M13 3.5l2 4.5-2 4.5"/>
mic   <path d="M6 2h4v6.5l-1 1H7l-1-1z"/><path d="M3.5 7v2.5l2.5 2.5h4l2.5-2.5V7M8 12v2.5M5.5 14.5h5"/>
pwr   <path d="M9.5 1.5L3.5 9h4.5l-1.5 5.5L13 6.5H8.5z"/>
bell  <path d="M8 2l-4 3v5l-1.5 2h11L12 10V5z"/><path d="M6.5 14.5h3"/>
chev  <path d="M4 6l4 4 4-4"/>
```
The builder draws the missing variants in the same style: Wi-Fi signal levels and disconnected, ethernet, Bluetooth
connected/off, volume muted, mic muted, power-saver / balanced / performance, bell with do-not-disturb, search, and the
power-menu actions.

### 4.5 Wallpaper

The red *Akira* poster (source: `~/Pictures/Wallpapers/akira-poster-red-source.png`, 1659x2212, portrait), darkened.
Bake one 2560x1440 image: poster scaled to full height on the right, the left filled with a vertical gradient that
matches the poster (dark red top `#2a0103` → `#da2228`), the "4K Ultra HD" logo removed, then darkened (~42 %
brightness) with a vignette. Bake a second, blurred copy for the lock screen (no runtime blur on the software backend).
hyprpaper keeps serving the wallpaper.

## 5. Components

### 5.1 Top bar (Quickshell, existing `Bar.qml` restyled)

Full width, 34 px, exclusive zone, on every non-`Virtual-*` screen. Background: horizontal gradient from Poster red
(left) into Panel (~42 % of the width); 2 px Kaneda line at the bottom.
- **Left:** red cut tag `NC//01` (short host + active workspace, two digits). Then workspaces 1-4 as squares: active
  10 px Kaneda, occupied 8 px filled grey, empty 8 px outline. Click = focus. Then the active window's title,
  uppercase Chakra Petch (`class // title`), truncated.
- **Center (exact screen center):** `HH:MM` big in Chakra Petch with seconds smaller in Kaneda, then the date
  (`MAR 24.11.26`, locale day name). Click = calendar popup (a CutPanel).
- **Right:** sensors (icon + 5-segment meter + value, cyan): CPU %, RAM used, GPU temperature. Thresholds: amber above
  75 % / 80 °C, red above 90 % / RAM nearly full. Hover = detail tooltip (cores, VRAM, upload). Then status icons:
  Wi-Fi (signal in the icon), Bluetooth (dim when off), volume (wheel = ±5 %, click = mute, muted = struck/dim), mic,
  power profile (click cycles, icon changes), notifications (amber square badge when unread). Then a chevron that opens
  the tray dropdown.
- **Tray dropdown:** CutPanel with brackets, header `TRAY // n` + `常駐`, grid of tray icons, left/right/middle click
  and scroll behave as today (`item.display()` menus need the existing `UseQApplication` pragma). Closes on click outside.

### 5.2 Dock (existing `Dock.qml` restyled)

Keep all current behavior (pinned + open apps, cycle, raise, restore from `special:min`, middle click = new instance,
dodge windows, reveal strip on the right edge). New:
- Panel on the right edge: top-left corner cut, bottom-left corner square with a red bracket, faint red border.
- Icons desaturated/dim; the focused app's icon and the hovered icon show full color.
- Window indicators as small red squares (faded = minimized).
- Slide in/out from the right instead of appearing (plan note: keep the surface mapped, animate x, use an input mask).

### 5.3 Window frames (Hyprland + hyprbars)

- `decoration.rounding` ~12-14 with `rounding_power = 1.0` (gives four 45° cuts; verified live). Border 2 px: active
  Kaneda, inactive `#2a2f3e`.
- **hyprbars only on floating windows** (user decision): never on tiled windows, fullscreen/maximized windows or games
  (Steam/Proton/Wine/gamescope windows excluded by rule even when floating).
- **hyprbars** (official hyprland-plugins, tag `v0.57.0`, verified working on 0.57.2 with the Lua config in a nested
  Hyprland): `bar_precedence_over_border = true` and `bar_part_of_window = true` (border wraps the bar and the cut applies
  to it), `bar_height` ~24, title left-aligned in Chakra Petch, dark bar (active window bar tinted dark red with the
  title in Kaneda), round buttons as the plugin draws them (user accepted round), close button Kaneda.
  `on_double_click` = toggle maximized fullscreen (same as Super+Alt+↑). Lua API: `hl.plugin.load(path)`,
  `hl.config({ plugin = { hyprbars = {...} } })`, `hl.plugin.hyprbars.add_button({...})`.
- A small script (in this repo) rebuilds the enabled plugins against the installed headers after each Hyprland update
  (manual run or pacman hook, builder's call) and the config only loads a plugin when its `.so` exists.

### 5.4 Launcher (new, Quickshell)

Replaces `rofi -show drun` on Super+Space, Alt+F1, Alt+F3, Ctrl+Escape. Centered CutPanel on HDMI-A-1 with the tab
`RUN // 起動`, search field, results filtered while typing, dimmed icons like the dock with the selected row highlighted
in Kaneda. Reuse the dock's app data (`DesktopEntries`, launch through `uwsm app --`). Keyboard: type, arrows, Enter,
Escape. Opened from Hyprland via Quickshell IPC (`qs ipc` / `IpcHandler`) or a global shortcut.

### 5.5 Notifications (new, Quickshell; replaces mako)

Quickshell becomes the notification server; mako is removed from autostart (and its config retired). Each notification
is a CutPanel with the tab `NOTIF // <APP>` (square top-left) and a cyan Japanese label (`通知`), top-right below the
bar, HDMI-A-1 only. Parity with today: default 10 s timeout and app-requested timeouts ignored, dismiss all, actions and
icons, urgent ones in Kaneda. History and do-not-disturb from the bell icon. Never takes keyboard focus.

### 5.6 Lock screen (new, Quickshell, separate process)

`WlSessionLock` + PAM (`Quickshell.Services.Pam`), run as its own Quickshell instance (own config dir), not inside the
bar process, so either can crash without affecting the other. hypridle's `lock_cmd` and the lock binds
(`loginctl lock-session`) switch from hyprlock to it; keep hyprlock installed as a fallback until the new lock is proven.
Layout (approved mockup): blurred dark poster background; top-left red hazard stripes + `SESSION SUSPENDED // LOCKED`
+ `セッション停止 // 認証待ち`; top-right host/uplink/power profile; center big clock with red seconds, `OPERATOR //
<user>`, date; password box = CutPanel with tab `AUTH // PASSPHRASE 認証` and a failure counter, one cell per typed
character; bottom status line with Caps Lock (amber when on), keyboard layout, network, power. Must cover every output
(including Sunshine virtual screens).

### 5.7 Login screen (SDDM)

Install SDDM and switch from plasma-login-manager (root change: snapper snapshot, backups, `pkexec` script with log).
QML theme reusing the lock layout: `NETWATCH // NODE NITROCACHY`, clock, a `WHOAMI` CutPanel with the user and the
password cells, session selector (Hyprland via uwsm), and outlined buttons REBOOT / SHUTDOWN. No "Windows 10" button
(user decision: GRUB cannot do a one-time boot on this btrfs `/boot`, and any other route needs a passwordless root path;
Windows stays reachable from the GRUB menu). Must appear on the external monitor. `pam_gnome_keyring` keeps unlocking the keyring (plan requirement).
Verify after reboot before calling it done.

### 5.8 Apps and terminal

- kitty: JetBrains Mono, colors derived from the palette (background Asphalt/Panel, red Kaneda, cyan Neo-Tokyo, yellow
  Searchlight, green Tetsuo sky, magenta Neon; the builder derives blue and bright variants keeping readable contrast).
- KDE/Qt apps: a `kdeglobals` color scheme from the palette (selection Kaneda, links cyan).
- GTK apps: matching colors (gtk-3/gtk-4 CSS overrides or a palette-based theme, builder's call).
- starship prompt (today `starship-neon-ninja`): palette colors.
- Mousepad: a GtkSourceView style scheme from the palette.
- These files are shared with the Plasma session (kept as rollback until phase 5). They apply globally; Plasma may get
  the Akira colors, and logging into Plasma may rewrite the GTK settings (re-run `install.sh` afterwards).

### 5.9 Extras (last stage)

- Alt+Tab switcher in Quickshell with window thumbnails (`ScreencopyView` on toplevels), CutPanel style. Behavior:
  hold Alt, Tab / Shift+Tab move, release Alt switches; most-recently-used order; windows of all workspaces on
  HDMI-A-1 including minimized ones (`special:min`, restored on pick). If thumbnails
  cost too much memory or don't work on the software backend, fall back to icons + titles. Replaces the current
  `cycle_next` bind.
- Menus for the status icons: Wi-Fi networks, Bluetooth devices, audio output/input with volume, each a CutPanel. Use
  Quickshell services where 0.3.2 has them (Pipewire, Bluetooth; check for a NetworkManager service), otherwise call
  `nmcli` / existing tools.
- Shake-to-find cursor: hypr-dynamic-cursors plugin, built by the same rebuild script; verify it supports 0.57 first.
- Power menu (today wlogout) redrawn as a Quickshell CutPanel (lock, log out, suspend, reboot, shut down; no Windows
  button, see 5.7).
- Film-grain screen shader (Hyprland `screen_shader`), optional: a keybind toggles it, and it switches off by itself
  while a game or any fullscreen window is on screen (builder picks the trigger: fullscreen state, gamemode, or game
  window classes). Keep it subtle and static-cost; measure the GPU cost and report it.

## 6. Approaches considered

1. **Start from an existing rice (e.g. CyberArch-Shell).** Rejected: AGS instead of Quickshell, no license, copies
   Cyberpunk 2077, and it would replace the bar and dock that already work.
2. **Mix tools: Quickshell bar/dock plus themed mako, rofi and hyprlock.** Rejected: none of them can draw chamfered
   corners or tabs, so the corner rule would break on the surfaces seen most.
3. **Everything visible in Quickshell, built on the current bar and dock, plus hyprbars for window titles.** Chosen
   (user approved): one theme module and one `CutPanel` component shared by every surface; lock in a separate process.

## 7. Stages

Each stage leaves a working desktop and is measured (`desktop-mem`) before the next one starts.
1. Foundation: fonts, palette/theme module, `CutPanel`, Corte icons, wallpaper images.
2. Top bar.
3. Dock restyle + slide animation.
4. Window frames + hyprbars + plugin rebuild script.
5. Launcher.
6. Notifications (mako out).
7. Lock screen, then SDDM.
8. kitty, KDE and GTK colors.
9. Extras: Alt+Tab, status menus, shake cursor, power menu, film-grain shader.

## 8. Decided by the user

Dark theme; Akira as visual reference inside a cyberpunk feel; clean desktop (HUD only in shell surfaces); bar
direction "B" with no slogan and no AKIRA lettering; left red cut tag; square workspaces; clock + date with seconds in
the center; sensors with icons and meters in cyan; status icons Wi-Fi/Bluetooth/volume/mic/power/notifications; tray in
a dropdown; Corte icon style; fonts Chakra Petch + JetBrains Mono + Noto Sans CJK JP; window frames with cut corners plus
hyprbars title bar on floating windows only, round buttons; no Windows button on the login screen or power menu;
optional film-grain shader with a toggle and auto-off in games; dock with dimmed icons; lock screen in Quickshell with the darkened poster; wallpaper
= the same poster, darkened; own Quickshell launcher; approach 3.

## 9. Calls made by the designer (user may override)

- Apps that draw their own title bar (Brave, Chrome, Zen, Discord, Steam; check Unity) get no hyprbars bar, via window
  rules, to avoid double bars.
- The SDDM theme lists every installed session (Hyprland via uwsm by default, Plasma while it exists).
- starship and Mousepad themes join stage 8 (they were on the migration plan's phase 4 list).
- Alt+Tab behavior as in 5.9.
- `rofi -show run` (Super+R, Alt+F2) and the clipboard picker (Super+V) stay on rofi, themed with the palette, until the
  launcher grows those modes.
- Tray icons in the dropdown are dimmed until hovered, like the dock.
- Clicking the `NC//01` tag opens the launcher.
- Notifications move from mako to Quickshell (required by the corner rule).
- wlogout is replaced by a Quickshell power menu (stage 9).
- hyprpolkitagent stays; no OSD.
- The wallpaper is baked (darkened and blurred offline) instead of processed at runtime.

## 10. Left to the builder

File layout inside `~/.config/quickshell/` (keep the current `shell.qml`/`Bar.qml`/`Dock.qml` structure growing into a
theme module + components); exact sizes, spacing and chamfer size; how the clock gets fixed-width digits; sensor sources
and polling (one long-running `nvidia-smi -l` or similar, not one spawn per tick); IPC mechanism for the launcher and
lock; plugin rebuild trigger; kitty/GTK color derivation; memory budget enforcement (report PSS per stage; flag if the
main Quickshell process grows past ~150 MB PSS).
