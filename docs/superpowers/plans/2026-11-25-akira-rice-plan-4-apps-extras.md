# Akira rice, plan 4: apps, terminal and extras — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stages 8-9 of the spec: Akira colors for kitty, starship, Mousepad, Qt/KDE and GTK apps; then the extras — Quickshell power menu, Alt+Tab switcher, Wi-Fi/Bluetooth/audio menus, shake-to-find cursor, optional film-grain shader.

**Architecture:** Color files are generated from the spec palette and installed through `hypr/install.sh` (they apply globally, spec 9). Extras are new Quickshell components using the `akira` module, opened by `IpcHandler` targets bound in `binds.lua`; the cursor plugin reuses `build-hypr-plugins.sh`; the shader is a GLSL file toggled by a Lua bind and switched off by a fullscreen/game hook in `workspaces.lua`-style Lua.

**Tech Stack:** kitty, starship, GtkSourceView 4 style schemes, KDE `.colors` schemes + `plasma-apply-colorscheme`, Breeze GTK `colors.css`, Quickshell 0.3.2 (`ScreencopyView`, `Quickshell.Networking`, `Quickshell.Bluetooth`, Pipewire), hypr-dynamic-cursors, Hyprland `decoration.screen_shader`.

**Spec:** `docs/superpowers/specs/2026-11-24-akira-rice-design.md` (5.8, 5.9, 9). Depends on plans 1-2.

## Global Constraints

- Same as plan 1's Global Constraints.
- Palette exactly as spec 4.1. ANSI mapping for terminals: black `#0b0c11`, red `#e0262b`, green `#5fa096`, yellow `#f0a040`, blue `#4f86d9` (derived), magenta `#c24a9c`, cyan `#3fd0d8`, white `#d9dce4`; bright variants ~12 % lighter; bright black `#4a4f60`; background `#0b0c11`, foreground `#d9dce4`, cursor `#e0262b`, selection background `#5c0709`.
- Keep kitty's font (`JetBrainsMono Nerd Font`) and `background_opacity 0.92`; keep starship's module layout, change only colors.
- Before editing any existing user config (`~/.config/kitty/kitty.conf`, `~/.config/starship.toml`, `~/.config/kdeglobals`, `~/.config/gtk-*/`), copy its current content into the repo first (if the repo does not track it yet) so `install.sh` keeps a backup and the change is a reviewable diff.
- Bind changes: Super+X and Ctrl+Alt+Delete → power menu; Alt+Tab → switcher. Remove nothing else.

## Review Focus

1. Alt+Tab with only one window, with zero windows, with minimized windows, and released very quickly (tap) → switches to the previous window on a tap, never leaves the switcher stuck open (Task 3 checks).
2. Thumbnails of windows on other workspaces or minimized (not rendered) → placeholder icon instead of a black or stale frame (Task 3 check).
3. Wi-Fi menu when NetworkManager is unavailable or Wi-Fi is off → a clear "WI-FI OFF" state with a toggle, no errors (Task 4).
4. Film grain on, then a game goes fullscreen → shader off within a second and back on after leaving fullscreen only if the user had it on (Task 5).
5. kitty opened inside the Plasma session → still readable (global colors, spec 9) (Task 1 check).

---

### Task 1: Terminal and app colors

**Files:**
- Create: `hypr/home/.config/kitty/akira.conf`; modify `hypr/home/.config/kitty/kitty.conf` (copied from `~/.config/kitty/kitty.conf`, its inline color block replaced by `include akira.conf`)
- Modify: `hypr/home/.config/starship.toml` (copied from `~/.config/starship.toml`): add `[palettes.akira]` with the palette names mapped onto the same keys `tokyo_night` uses, set `palette = "akira"`
- Create: `hypr/home/.local/share/gtksourceview-4/styles/akira.xml` (+ the same file under `gtksourceview-5/styles/` if Mousepad uses GtkSourceView 5 — check `ldd $(which mousepad) | grep gtksourceview`); set it with `gsettings set org.xfce.mousepad.preferences.view color-scheme akira` from `hypr/bin/apply-akira-colors.sh`
- Create: `hypr/home/.local/share/color-schemes/Akira.colors` (KDE scheme: View/Window/Button/Selection/Tooltip/Complementary/Header sets from the palette; selection `#e0262b` with white text; links `#3fd0d8`; visited `#c24a9c`; negative `#e0262b`, neutral `#f0a040`, positive `#5fa096`)
- Create: `hypr/bin/apply-akira-colors.sh` — runs `plasma-apply-colorscheme Akira`, writes `~/.config/gtk-3.0/colors.css` and `~/.config/gtk-4.0/colors.css` with the Breeze `@define-color` names regenerated from the scheme (use the existing files as the template for the variable list), sets the Mousepad scheme; idempotent.

**Interfaces:** Produces nothing other tasks consume.

- [ ] **Step 1: Check script first** `hypr/tests/colors-check.sh`: fails unless `kitty +runpy 'from kitty.config import load_config; c=load_config(); print(c.background)'` prints `#0b0c11`, `starship print-config palette` shows `akira`, `kreadconfig6 --group General --key ColorScheme` prints `Akira`, `grep -q "#e0262b" ~/.config/gtk-3.0/colors.css`, and `gsettings get org.xfce.mousepad.preferences.view color-scheme` prints `'akira'`. Run → FAIL.
- [ ] **Step 2: Implement** the files, `sh hypr/install.sh`, `sh hypr/bin/apply-akira-colors.sh`.
- [ ] **Step 3: Run the check** → PASS. Screenshot kitty (with `fastfetch` and a colored `ls`), Dolphin, Mousepad; compare tones with the mockups (`desktop.html`): dark panel, red selection, cyan links. Text must stay readable (no red-on-dark-red body text).
- [ ] **Step 4: Commit.**

### Task 2: Power menu

**Files:**
- Create: `hypr/home/.config/quickshell/PowerMenu.qml`; modify `shell.qml`, `binds.lua` (Super+X, Ctrl+Alt+Delete → `qs ipc call power toggle`)
- Modify: `akira/icons.js` + icon tests: add `lock`, `logout`, `suspend`, `reboot`, `shutdown` (Corte rules)

**Interfaces:** `IpcHandler { target: "power"; function toggle(): void }`.

Centered `CutPanel { tab: "SYSTEM // 電源"; brackets: "" }` on HDMI-A-1 over a dimmed full-screen catcher; five outlined `Theme.red` buttons with Corte icons and labels `LOCK`, `LOG OUT`, `SUSPEND`, `REBOOT`, `SHUT DOWN`; keyboard: arrows + Enter, Escape closes, first letters (L/O/S/R/D) as shortcuts. Actions: `loginctl lock-session`, `uwsm stop`, `systemctl suspend`, `systemctl reboot`, `systemctl poweroff`. REBOOT and SHUT DOWN ask for a second press within 3 s (button label turns to `CONFIRM`). No Windows entry (spec 5.7).

- [ ] **Step 1: Icon tests** for the five names (same straight-line rule) → FAIL → draw them → PASS.
- [ ] **Step 2: Implement**, install, restart, reload.
- [ ] **Step 3: Checks** (never trigger reboot/poweroff/suspend/logout for real while the user is away): open/close via binds and IPC; keyboard navigation; the confirm state appears and times out; LOCK is safe to test only as "the command line that would run" — verify by temporarily pointing actions at `notify-send` in a scratch copy, then revert. Screenshot vs the style of `corners.html`.
- [ ] **Step 4: Commit.**

### Task 3: Alt+Tab switcher

**Files:**
- Create: `hypr/home/.config/quickshell/Switcher.qml`; modify `shell.qml`, `binds.lua`
- Modify: `akira/logic.js` + tests (`mruOrder`, `nextIndex`)

**Interfaces:** `mruOrder(addresses: string[], focusHistory: string[]) -> string[]` (most recent first, unknown ones appended in input order); `nextIndex(i: int, n: int, step: int) -> int` (wraps; n = 0 → -1). `IpcHandler { target: "switcher"; function next(): void; function prev(): void; function commit(): void; function cancel(): void }`.

Behavior (spec 5.9): binds `ALT + Tab` → `qs ipc call switcher next`, `ALT + SHIFT + Tab` → `prev`, release of Alt (`hl.bind` with the release flag on `ALT_L`; check the Lua bind options in `/usr/share/hypr/stubs/hl.meta.lua`) → `commit`, Escape while open → `cancel`. Quickshell keeps a focus history from `Hyprland.activeToplevel` changes. Panel: `CutPanel { tab: "SWITCH // 切替" }` centered, a row of cards (thumbnail via `ScreencopyView { captureSource: toplevel; live: false }` ~240x150, app icon + title below, selected card border `Theme.red`); minimized (`special:min`) or unmapped windows show their app icon instead of a thumbnail. Commit = focus + raise (+ restore from `special:min`), same dispatch strings as `Dock.qml`'s `focus()`. A tap (next + commit within ~150 ms) switches to the previous window without showing the panel. If `ScreencopyView` fails or costs more than ~40 MB PSS for 6 windows on the software backend, fall back to icons + titles and say so in the report.

- [ ] **Step 1: Failing tests** `mruOrder(["a","b","c"], ["c","a"])` → `["c","a","b"]`; `nextIndex(2,3,1) === 0`; `nextIndex(0,3,-1) === 2`; `nextIndex(0,0,1) === -1` → FAIL → implement → PASS.
- [ ] **Step 2: Implement**, install, restart, reload.
- [ ] **Step 3: Checks** (Review Focus 1-2): tap Alt+Tab toggles between two windows; hold + Tab ×3 cycles with the panel visible; Shift reverses; one window / no windows → no panel, no error; minimized window shows its icon and is restored on pick; window on another workspace is switched to. `desktop-mem akira-switcher` with 6 windows open.
- [ ] **Step 4: Commit.**

### Task 4: Status menus

**Files:**
- Create: `hypr/home/.config/quickshell/bar/WifiMenu.qml`, `bar/BluetoothMenu.qml`, `bar/AudioMenu.qml`; modify `bar/StatusIcons.qml` (click opens the menu instead of the plan 1 fallbacks `nm-connection-editor` / `blueman-manager`)

**Interfaces:** none for other tasks.

Each menu is a `PopupWindow` under its icon with `CutPanel { brackets: "main" }`, closed by `HyprlandFocusGrab`:
- Wi-Fi `WI-FI // 無線`: on/off toggle, current network, list of visible networks (signal icon, lock icon for secured), click connects known networks; unknown secured ones open `nm-connection-editor` (no password entry in this plan). Use `Quickshell.Networking`; fall back to `nmcli -t` via `Process` if the module lacks scanning.
- Bluetooth `BLUETOOTH // 青歯`: adapter toggle, paired devices with connect/disconnect, battery when exposed; "MANAGE" opens `blueman-manager`.
- Audio `AUDIO // 音声`: output device list (default marked), volume slider, input device list with mic volume, using Pipewire nodes.

- [ ] **Step 1: Implement**, install, restart.
- [ ] **Step 2: Checks:** each menu opens/closes; toggling Wi-Fi off and on restores the connection (do it once, with the user's network known); Bluetooth list shows paired devices; switching the audio output moves playback (`paplay /usr/share/sounds/freedesktop/stereo/bell.oga` if present); Review Focus 3 with Wi-Fi off. Screenshot vs style.
- [ ] **Step 3: Commit.**

### Task 5: Shake-to-find cursor and film grain

**Files:**
- Modify: `hypr/bin/build-hypr-plugins.sh` (also build hypr-dynamic-cursors from `https://github.com/VirtCode/hypr-dynamic-cursors`, newest tag/commit that supports 0.57 — check its README/compat table; if none supports 0.57 yet, skip it and say so)
- Modify: `hypr/home/.config/hypr/decor.lua` (load it when the `.so` exists; `shake` mode only, other modes off)
- Create: `hypr/home/.config/hypr/shaders/grain.frag` (static-cost film grain: hash noise from `gl_FragCoord` + a slow time seed, ~4 % luminance amplitude, no blur)
- Create: `hypr/home/.config/hypr/grain.lua` (`require` from `hyprland.lua`): `grain_toggle()` bound to `SUPER + ALT + G` sets/clears `decoration.screen_shader`; remembers the user's choice; on fullscreen enter (any window) or a game class focused it clears the shader, on leave it restores the remembered state. Default: off.

**Interfaces:** none.

- [ ] **Step 1: Cursor:** extend and run the build script; nested test (plan 1 Task 6 method) that the plugin loads and the config shows no error overlay; then `hyprctl reload` live. Check: shaking the mouse enlarges the cursor, normal movement does not.
- [ ] **Step 2: Grain:** implement; toggle on → visible subtle grain (screenshot, zoomed crop); `hyprctl clients` fullscreen test: make kitty fullscreen → shader cleared within 1 s, leave → restored (Review Focus 4); toggle off → no shader. Measure GPU cost: `nvidia-smi --query-gpu=utilization.gpu --format=csv -l 1` for 10 s idle with grain off vs on; report both.
- [ ] **Step 3: Commit.**
