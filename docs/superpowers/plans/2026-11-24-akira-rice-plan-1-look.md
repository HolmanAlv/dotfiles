# Akira rice, plan 1: foundation, bar, dock, window frames — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stages 1-4 of the spec: shared Akira theme module, restyled top bar, restyled sliding dock, chamfered window frames with hyprbars on floating windows.

**Architecture:** A QML module `akira/` inside the Quickshell config (explicit `qmldir`) holds the palette (`Theme` singleton), pure logic (`logic.js`, unit-tested with node), icon path data (`icons.js`) and three visual components (`CutPanel`, `Tag`, `Icon`) drawn with QtQuick Shapes so they work on the software scene graph. Bar and dock import it. Window frames are Hyprland config plus the hyprbars plugin built from source by a repo script.

**Tech Stack:** Hyprland 0.57.2 (Lua config), Quickshell 0.3.2 (QML, `QT_QUICK_BACKEND=software`), QtQuick.Shapes, node 24 (`node --test`) for logic tests, ImageMagick (`magick`), hyprland-plugins tag `v0.57.0`.

**Spec:** `docs/superpowers/specs/2026-11-24-akira-rice-design.md` (sections 3, 4, 5.1-5.3, 7 stages 1-4). Later plans: 2 = launcher + notifications, 3 = lock + SDDM, 4 = apps + extras.

## Global Constraints

- Everything written into files (code, comments, commit messages, labels) in English; UI copy exactly as the spec gives it (`NC//01`, `TRAY // n`, `常駐`).
- Palette hex values and fonts exactly as spec 4.1/4.2; sensors in Neo-Tokyo `#3fd0d8`; thresholds amber > 75 % / > 80 °C, red > 90 % / > 90 °C / RAM > 90 %.
- Repo paths: config lives in `hypr/home/` and reaches `$HOME` only through `sh hypr/install.sh` (copies, backs up changed files as `*.bak-YYYYMMDD`). Never edit `~/.config` directly; edit the repo, then install.
- Apply Quickshell changes with `systemctl --user restart quickshell`; read errors with `journalctl --user -u quickshell -n 50 --no-pager`. Apply Hyprland changes with `hyprctl reload` (virtual-output rule files survive it).
- No bar/dock on outputs whose name starts with `Virtual-`; keep the current filter in `shell.qml`.
- Never start/stop `tablet-display@*` / `third-display@*` units. Never `pkexec` in this plan (nothing here needs root).
- Commits: the user commits the dotfiles only when they ask. Each task ends with `git add` of its files; run `git commit` only if the user has authorized commits for this plan.
- Memory: run `~/.local/bin/desktop-mem <label>` where a task says so and paste the `quickshell`/`qs` line and TOTAL into the task report. Flag if the main Quickshell process passes ~150 MB PSS.
- Circuit breaker: after 2 failed attempts on the same problem, stop and report.

## Review Focus

1. A Sunshine virtual screen appears or disappears while Quickshell runs → bar/dock never show on it and nothing crashes (`shell.qml` filter stays; Task 4 checks it with an unused headless output).
2. `nvidia-smi` missing, failing, or printing `[N/A]` → GPU shows `--` and nothing loops or spams the journal (`parseGpu` test in Task 1; Process restart back-off in Task 4).
3. Very long, empty or Japanese window titles → title elides and never overlaps the centered clock (Task 4 manual check with a long title).
4. A fullscreen game is focused and the pointer hits the right edge → the dock must not slide over the game (`dockShouldShow` test in Task 1, wired in Task 5).
5. Fullscreen and tiled windows never get a hyprbars bar, games never do even when floating (Task 6 checks in a nested Hyprland before the live session).

---

### Task 1: Logic library and its tests

**Files:**
- Create: `hypr/home/.config/quickshell/akira/logic.js` (first line `.pragma library`; plain functions, no QML types)
- Create: `hypr/tests/quickshell-logic.test.mjs`
- Run first: `~/.local/bin/desktop-mem akira-baseline`

**Interfaces:**
- Produces (all pure, used by Tasks 3-5):
  - `cornerCuts(hasTab: bool, brackets: string) -> {tl, tr, br, bl: bool}` — `true` = corner is cut. `brackets` is `""`, `"main"` (square tl + br) or `"mirror"` (square tr + bl). A tab makes tl square.
  - `cutPolygon(w: number, h: number, c: number, cuts: object) -> number[][]` — closed outline clockwise starting at the top edge; a cut corner contributes two points, a square corner one.
  - `cpuPercent(prev: string, cur: string) -> number` — two `/proc/stat` `cpu ` lines; busy share 0-100 of the delta; idle = idle + iowait.
  - `memInfo(text: string) -> {usedGiB, totalGiB, ratio}` — from `/proc/meminfo`; used = MemTotal − MemAvailable.
  - `parseGpu(line: string) -> {temp, vramUsedMiB, vramTotalMiB} | null` — one `nvidia-smi --query-gpu=temperature.gpu,memory.used,memory.total --format=csv,noheader,nounits` line; `null` on anything unparsable (`[N/A]`, empty).
  - `level(value: number, warn: number, crit: number) -> "normal" | "warn" | "crit"` — strictly greater than the threshold.
  - `segments(ratio: number, n: number) -> integer` — lit meter segments, ratio clamped to 0..1, rounded.
  - `wsState(id: int, focusedId: int, occupied: int[]) -> "active" | "occupied" | "empty"`.
  - `hostTag(wsId: int) -> string` — `"NC//" + two-digit id`.
  - `wifiIcon(connected: bool, strength: number) -> "wifi-off" | "wifi-1" | "wifi-2" | "wifi-3"` — strength 0..1; thirds.
  - `profileIcon(profile: int) -> "saver" | "balanced" | "perf"` — 0, 1, 2 as Quickshell's `PowerProfile` enum.
  - `dockShouldShow(covered: bool, revealed: bool, fullscreen: bool) -> bool` — `!fullscreen && (!covered || revealed)`.

- [ ] **Step 1: Write the failing tests** in `hypr/tests/quickshell-logic.test.mjs`. Load the library with `node:vm`: read the file, drop the `.pragma library` line, `vm.runInNewContext(src, ctx)`, read functions from `ctx`. Use `node:test` + `node:assert/strict`. Assertions:

```js
deepEqual(cornerCuts(false, ""),       {tl:true,  tr:true,  br:true,  bl:true})
deepEqual(cornerCuts(true, ""),        {tl:false, tr:true,  br:true,  bl:true})
deepEqual(cornerCuts(false, "main"),   {tl:false, tr:true,  br:false, bl:true})
deepEqual(cornerCuts(false, "mirror"), {tl:true,  tr:false, br:true,  bl:false})
deepEqual(cutPolygon(100, 50, 10, {tl:true,tr:false,br:false,bl:false}), [[10,0],[100,0],[100,50],[0,50],[0,10]])
equal(cutPolygon(100, 50, 10, cornerCuts(false,"")).length, 8)
equal(cpuPercent("cpu  100 0 100 800 0 0 0 0", "cpu  150 0 150 900 0 0 0 0"), 50)
equal(cpuPercent("cpu  1 0 1 1 0 0 0 0", "cpu  1 0 1 1 0 0 0 0"), 0)            // no delta → 0, not NaN
deepEqual(memInfo("MemTotal: 16000000 kB\nMemFree: 1 kB\nMemAvailable: 4000000 kB\n").ratio, 0.75)
deepEqual(parseGpu("54, 1200, 4096"), {temp:54, vramUsedMiB:1200, vramTotalMiB:4096})
equal(parseGpu("[N/A], [N/A], [N/A]"), null); equal(parseGpu(""), null)
equal(level(75, 75, 90), "normal"); equal(level(76, 75, 90), "warn"); equal(level(91, 75, 90), "crit")
equal(segments(0.5, 5), 3); equal(segments(1.7, 5), 5); equal(segments(-1, 5), 0)
equal(wsState(2, 2, [1,2]), "active"); equal(wsState(1, 2, [1,2]), "occupied"); equal(wsState(3, 2, [1,2]), "empty")
equal(hostTag(1), "NC//01"); equal(hostTag(12), "NC//12")
equal(wifiIcon(false, 1), "wifi-off"); equal(wifiIcon(true, 0.2), "wifi-1"); equal(wifiIcon(true, 0.9), "wifi-3")
equal(profileIcon(0), "saver"); equal(profileIcon(2), "perf")
equal(dockShouldShow(true, true, true), false); equal(dockShouldShow(false, false, false), true); equal(dockShouldShow(true, false, false), false)
```

- [ ] **Step 2: Run and see it fail**
Run: `node --test hypr/tests/` — Expected: FAIL (file `akira/logic.js` missing).

- [ ] **Step 3: Implement every function above in `akira/logic.js`.** `.pragma library`, ES5-compatible syntax that QML's JS engine accepts (arrow functions and template strings are fine; no `export`, no `require`).

- [ ] **Step 4: Run and see it pass**
Run: `node --test hypr/tests/` — Expected: all tests pass.

- [ ] **Step 5: Stage** `git add hypr/home/.config/quickshell/akira/logic.js hypr/tests/quickshell-logic.test.mjs`

### Task 2: Fonts and wallpaper

**Files:**
- Create: `hypr/home/.local/share/fonts/ChakraPetch/` — `ChakraPetch-Regular.ttf`, `-Medium.ttf`, `-SemiBold.ttf`, `-Bold.ttf`, `OFL.txt` from `https://raw.githubusercontent.com/google/fonts/main/ofl/chakrapetch/`
- Create: `hypr/home/.config/fontconfig/conf.d/61-akira-cjk-jp.conf` — prefer `Noto Sans CJK JP` for `lang=ja` and as the CJK fallback of `sans-serif`/`monospace`. Do not touch the existing `fonts.conf` or `60-neon-ninja.conf`.
- Create: `hypr/bin/make-akira-wallpaper.sh` (not installed; run by hand)
- Modify: `hypr/home/.config/hypr/hyprpaper.conf` (path → the dark image)

**Interfaces:**
- Produces: font families `Chakra Petch`, `JetBrains Mono`, `JetBrainsMono Nerd Font`, `Noto Sans CJK JP` resolvable by fontconfig; `~/Pictures/Wallpapers/akira-poster-dark.png` and `~/Pictures/Wallpapers/akira-poster-dark-blur.png` (2560x1440, PNG). The blurred one is consumed by plan 3 (lock).

- [ ] **Step 1: Write the check first** — `hypr/tests/assets-check.sh`: exits non-zero unless `fc-list | grep -q "Chakra Petch"`, `fc-match 'sans-serif:lang=ja' family` prints `Noto Sans CJK JP`, both wallpapers exist with `magick identify -format %wx%h` = `2560x1440`, and the mean of the old logo area in the dark image (see Step 3) differs from the mean of a red patch 150 px above it by less than 8 % (logo gone). Run it: Expected FAIL.
- [ ] **Step 2: Download the four TTFs + OFL.txt into the repo folder**, add the fontconfig file, `sh hypr/install.sh`, `fc-cache -f`.
- [ ] **Step 3: Write `make-akira-wallpaper.sh [source] [outdir]`** (defaults `~/Pictures/Wallpapers/akira-poster-red-source.png`, `~/Pictures/Wallpapers`). Pipeline with `magick`: cover the "4K Ultra HD" logo (source coordinates ≈ x 40-500, y 2040-2170 of the 1659x2212 poster; confirm visually) with the surrounding red sampled next to it; scale the poster to height 1440 and place it flush right on a 2560x1440 canvas whose left part is the vertical gradient `#2a0103` (top) → `#7a0b10` (18 %) → `#c41c22` (32 %) → `#da2228` (40 % and below); darken to ~42 % brightness, saturation ×1.15, radial vignette (center ≈ 75 % x, 55 % y). Write `akira-poster-dark.png`, then a `-blur 0x18` copy as `akira-poster-dark-blur.png`. Run it.
- [ ] **Step 4: Point hyprpaper at the dark image**, install, restart hyprpaper (`pkill hyprpaper; uwsm app -- hyprpaper &` or `hyprctl hyprpaper reload ,<path>`).
- [ ] **Step 5: Run `sh hypr/tests/assets-check.sh`** — Expected: exit 0. Screenshot the desktop with `grim -o HDMI-A-1` and look at it: poster on the right, no seam, no logo.
- [ ] **Step 6: Stage** the fonts folder, conf file, both scripts, hyprpaper.conf.

### Task 3: `akira` module — Theme, Tag, CutPanel, Icon

**Files:**
- Create: `hypr/home/.config/quickshell/akira/qmldir`:
  ```
  module akira
  singleton Theme 1.0 Theme.qml
  CutPanel 1.0 CutPanel.qml
  Tag 1.0 Tag.qml
  Icon 1.0 Icon.qml
  Logic 1.0 logic.js
  Icons 1.0 icons.js
  ```
- Create: `akira/Theme.qml`, `akira/Tag.qml`, `akira/CutPanel.qml`, `akira/Icon.qml`, `akira/icons.js`
- Modify: `hypr/tests/quickshell-logic.test.mjs` (icons tests)
- Create: `hypr/tests/preview/shell.qml` (dev preview, not installed)

**Interfaces:**
- Consumes: `Logic.cornerCuts`, `Logic.cutPolygon` (Task 1).
- Produces:
  - `Theme` (singleton, `pragma Singleton`, root `QtObject`): colors `asphalt "#07080c"`, `panel "#0d0f15"`, `panelAlpha "#ee0b0c11"`, `line "#1d2130"`, `line2 "#2a2f3e"`, `fg "#d9dce4"`, `dim "#6b7080"`, `red "#e0262b"`, `poster "#5c0709"`, `cyan "#3fd0d8"`, `neon "#c24a9c"`, `amber "#f0a040"`, `teal "#5fa096"`; fonts `display "Chakra Petch"`, `mono "JetBrains Mono"`, `jp "Noto Sans CJK JP"`; sizes `barHeight 34`, `chamfer 13`; function `levelColor(level: string) -> color` (normal → `cyan`, warn → `amber`, crit → `red`).
  - `Tag { text: string; height: int (default 16); fontSize: real (default 9.5) }` — red block, Chakra Petch bold black text, right edge cut at 45° (polygon `[0,0],[w,0],[w-h/2,h],[0,h]`), width = text width + padding.
  - `CutPanel { tab: string (""); tabRight: string (""); brackets: string ("" | "main" | "mirror"); chamfer: int (Theme.chamfer); fillColor: color (Theme.panelAlpha); borderColor: color (Theme.line2); borderWidth: real (1.5); default property alias content }` — outline from `Logic.cutPolygon(width, height, chamfer, Logic.cornerCuts(tab !== "", brackets))`, drawn as one `Shape`/`ShapePath` (fill + stroke, `PathPolyline`). Tab = `Tag` at top-left; `tabRight` = dim Chakra Petch label at top-right; brackets = two 9x9 red L-marks (2 px) inset 4 px in the square corners.
  - `Icon { name: string; color: color (Theme.fg); size: int (16) }` — `Shape` scaled from a 16x16 viewBox, one `ShapePath` per entry of `Icons.ICONS[name]`: stroke width 1.5 (or the entry's `w`), `capStyle: ShapePath.SquareCap`, `joinStyle: ShapePath.MiterJoin`, `PathSvg { path: d }`; entries with `fill: true` are filled, not stroked.
  - `Icons.ICONS`: `{ name: [{d: string, fill?: bool, w?: number}] }`. Rects are written as paths (`<rect x="4" y="4" width="8" height="8"/>` → `M4 4h8v8h-8z`).

- [ ] **Step 1: Add failing icon tests** to the node test file (load `icons.js` the same way):
  - every name in `["cpu","ram","gpu","down","wifi-1","wifi-2","wifi-3","wifi-off","ethernet","bt","bt-off","vol","vol-mute","mic","mic-mute","saver","balanced","perf","bell","bell-dnd","chev"]` exists;
  - every `d` matches `/^[MmLlHhVvZz0-9 .,-]+$/` (straight segments only: the Corte rule forbids curves);
  - every coordinate stays inside 0..16.
  Run `node --test hypr/tests/` — Expected FAIL.
- [ ] **Step 2: Write `icons.js`** with the eleven paths from spec 4.4 (wifi as `wifi-3`, bt, vol, mic, pwr as `perf`) and draw the rest in the same style: 1.5 stroke look, square caps, only horizontal/vertical/45° lines. `wifi-1`/`wifi-2` = `wifi-3` with outer arcs removed; `-off`/`-mute`/`-dnd` variants add one 45° slash `M2 14L14 2`; `saver` = an angular leaf, `balanced` = an angular gauge with a needle, `ethernet` = an angular RJ45 plug. Run the tests — Expected PASS.
- [ ] **Step 3: Write `Theme.qml`, `Tag.qml`, `CutPanel.qml`, `Icon.qml` and `qmldir`** as specified in Interfaces.
- [ ] **Step 4: Write `hypr/tests/preview/shell.qml`**: `import "../../home/.config/quickshell/akira"`, one `FloatingWindow` (900x500, color `Theme.asphalt`) showing: `CutPanel` ×4 (plain, `tab: "NOTIF // DISCORD"`, `brackets: "main"`, `brackets: "mirror"`), one `Tag`, and every icon name in a row at size 32 in `Theme.fg`.
- [ ] **Step 5: Render check on the software backend.** Run `QT_QUICK_BACKEND=software qs -p hypr/tests/preview/shell.qml &`, wait 2 s, `grim` the window region (`hyprctl clients -j` for its geometry), then kill it. Expected: no QML errors on stderr; chamfers match `corners.html` (square corner only where the tab or brackets are); icons crisp, straight lines only. If QtQuick.Shapes does not render under the software backend, switch `CutPanel`/`Tag`/`Icon` to `Canvas` with the same polygons and paths (Canvas `Path2D` accepts SVG path strings) and re-run.
- [ ] **Step 6: Stage** the `akira/` folder, the preview, the test file.

### Task 4: Top bar

**Files:**
- Modify (rewrite): `hypr/home/.config/quickshell/Bar.qml` — layout only; delegates to:
- Create: `hypr/home/.config/quickshell/bar/Workspaces.qml`, `bar/ClockCenter.qml` (+ calendar popup), `bar/Sensors.qml` (non-visual data), `bar/SensorItem.qml`, `bar/StatusIcons.qml`, `bar/TrayMenu.qml`
- Modify: `hypr/home/.config/quickshell/shell.qml` — `import "akira"`; keep the `Virtual-` filter and the `UseQApplication` pragma.

**Interfaces:**
- Consumes: `Theme`, `Tag`, `CutPanel`, `Icon`, `Logic.*` (Tasks 1, 3).
- Produces: `Sensors` with properties `cpu: real` (0-100), `mem: var` (`memInfo` result), `gpu: var` (`parseGpu` result or `null`); `Bar.qml` keeps its root `PanelWindow` and `screen` property so `shell.qml` stays a two-line change.

Layout (spec 5.1): height `Theme.barHeight`, exclusive; background `Rectangle` with a horizontal gradient `Theme.poster` (alpha ~0.95) at 0 → `#1a0506` at 0.20 → `Theme.panelAlpha` at 0.42 → `Theme.panelAlpha` at 1; 2 px `Theme.red` line at the bottom.
- Left: `Tag { text: Logic.hostTag(focused ws id); height: Theme.barHeight }`, 12 px gap, `Workspaces` (ids 1-4; `Logic.wsState`; active 10x10 `Theme.red`, occupied 8x8 filled `#8a909c`, empty 8x8 1 px `#4a4f60` outline; 6 px spacing; click focuses as today), 18 px gap, active window title: Chakra Petch 11.5 px, letter spacing ~0.14 em, uppercase, `class // title`, `elide: Text.ElideRight`, width capped so it ends ≥ 24 px before the clock's left edge. Clicking the tag runs `Quickshell.execDetached(["rofi","-show","drun"])` until plan 2 brings the launcher.
- Center: `ClockCenter` anchored to the window's horizontal center: `HH:MM` Chakra Petch bold 19 px with each digit in a fixed-width box (`width = fontMetrics.advanceWidth("0")`), seconds 13 px `Theme.red`, date `ddd dd.MM.yy` uppercase dim 10.5 px (locale day name). `SystemClock { precision: SystemClock.Seconds }`. Click → `PopupWindow` below the clock with a `CutPanel { brackets: "main" }` holding `DayOfWeekRow` + `MonthGrid` (QtQuick.Controls), current day in `Theme.red`; `HyprlandFocusGrab` closes it on outside click.
- Right (right to left order on screen: sensors, divider, status, divider, chevron):
  - `Sensors`: CPU from `FileView { path: "/proc/stat" }` re-read every 2 s → `Logic.cpuPercent`; RAM from `/proc/meminfo` every 2 s → `Logic.memInfo`; GPU from one long-running `Process { command: ["nvidia-smi","--query-gpu=temperature.gpu,memory.used,memory.total","--format=csv,noheader,nounits","-l","2"] }` with `SplitParser` → `Logic.parseGpu`; on exit restart after 30 s (never a tight loop).
  - `SensorItem { icon; ratio; valueText; lvl }`: `Icon` in `Theme.levelColor(lvl)`, 5 segments 3x11 px (`Logic.segments`), value in JetBrains Mono 11 px. CPU: `Logic.level(cpu,75,90)`; RAM: ratio, value `"6.1G"`, `level(ratio*100,75,90)`; GPU: icon + `"54°"` (`"--"` when null), `level(temp,80,90)`, no meter. Hover tooltip (small `CutPanel` popup): CPU per-core not required, show cpu %, RAM `used/total G`, GPU VRAM `used/total MiB`.
  - `StatusIcons` (26 px cells, `Theme.fg` icons, dim when off): Wi-Fi (`Quickshell.Networking`; read `/usr/lib/qt6/qml/Quickshell/Networking/*.qmltypes` for the API; `Logic.wifiIcon`; `ethernet` icon when wired), Bluetooth (`Quickshell.Bluetooth` default adapter; `bt-off` dim when disabled), volume (existing Pipewire sink logic: wheel ±0.05 clamped, click mute, `vol-mute` dim), mic (default source, click toggles mute), power profile (`Logic.profileIcon`, click cycles as today; `saver` in `Theme.teal`, `perf` in `Theme.red`). Until plan 4's menus: click on Wi-Fi runs `nm-connection-editor`, click on Bluetooth runs `blueman-manager`. The bell icon comes with plan 2.
  - Chevron → `TrayMenu`: `PopupWindow` under the chevron, `CutPanel { brackets: "main" }`, header `TRAY // <count>` left + `常駐` (`Theme.jp`, `Theme.cyan`) right, 5-column grid of 30x30 cells, tray `IconImage` desaturated look via `opacity: 0.6` until hovered (no shader effects: software backend); left/right/middle click and wheel exactly as the current `Bar.qml` tray code (`display()` needs the popup window as parent); `HyprlandFocusGrab` closes it.

- [ ] **Step 1: Baseline screenshot** `grim -o HDMI-A-1` of the current bar (for the report).
- [ ] **Step 2: Implement** the files above; `sh hypr/install.sh`; `systemctl --user restart quickshell`.
- [ ] **Step 3: Check the journal** `journalctl --user -u quickshell -n 50 --no-pager` — Expected: no QML errors or warnings from these files.
- [ ] **Step 4: Visual check** — `grim -o HDMI-A-1`, crop the bar at 2x; compare with mockups `bar-icons.html` (option A) and `bar-b-v3.html`: tag, squares, centered clock with red seconds, cyan sensors, Corte icons, chevron.
- [ ] **Step 5: Behavior checks** (each must hold): workspace click switches; volume wheel/click/mute icon; mic click mutes; profile click cycles; tray dropdown opens, a right click on a tray icon shows its menu, outside click closes; calendar opens/closes; open a kitty with `kitty --title "$(printf 'X%.0s' {1..300})"` and confirm the title elides before the clock; `hyprctl output create headless Virtual-Zz` → no bar on it, then `hyprctl output remove Virtual-Zz` and the journal stays clean (Review Focus 1); temporarily point the GPU Process at a nonexistent binary, confirm `--` and one restart attempt per 30 s, then revert (Review Focus 2).
- [ ] **Step 6: Memory** `~/.local/bin/desktop-mem akira-bar` — report the qs line vs `akira-baseline`.
- [ ] **Step 7: Stage** the changed/new QML files.

### Task 5: Dock restyle and slide

**Files:**
- Modify: `hypr/home/.config/quickshell/Dock.qml`

**Interfaces:**
- Consumes: `Theme`, `CutPanel`, `Logic.dockShouldShow` (Tasks 1, 3).
- Produces: nothing new for other tasks; all current dock behavior unchanged (pinned list, `appId`, `launch`, `focus` cycling/raise/restore, middle click, 2 Hz `refreshToplevels` poll, `covered` geometry test).

Changes:
- Replace the two `PanelWindow`s (trigger strip + dock) with one always-mapped `PanelWindow` (`anchors.right`, `ExclusionMode.Ignore`, namespace `dock`, width `dockWidth`, transparent). Content item slides on `x` between `0` (shown) and `dockWidth` (hidden) with `Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }`. Input: `mask: Region { item: shown ? content : edgeStrip }`, where `edgeStrip` is a 1 px wide item at the right edge as tall as the dock; hovering it sets `revealed = true` (same 600 ms hide timer as today).
- `shown = Logic.dockShouldShow(covered, revealed, fullscreen)` where `fullscreen` = the monitor's active workspace has a fullscreen toplevel (`lastIpcObject.fullscreen` > 0 on any of its toplevels); while `fullscreen`, the edge strip also ignores hovers.
- Background: `CutPanel` with only the top-left cut and the bottom-left square with a red bracket — `chamfer: 14`, `borderColor: "#88e0262b"`, a custom bracket at bottom-left only (the right edge touches the screen, so tr/br are square without ornament: this is the documented dock exception in the spec 5.2). Simplest: give `CutPanel` an optional `cutsOverride: var` (null by default) used instead of `Logic.cornerCuts` when set, and an optional `bracketCorners: var` (e.g. `["bl"]`); add both to `CutPanel` and its preview.
- Icons: `opacity: 0.55` and a desaturated look when not focused/hovered; focused app (`Hyprland.activeToplevel` in its windows) and hovered icon at full opacity. (Grayscale needs shader effects that the software backend lacks; opacity is the approved fallback — if `MultiEffect { saturation: -1 }` renders correctly under `QT_QUICK_BACKEND=software`, use it.)
- Indicators: 4x4 `Theme.red` squares, faded (`opacity 0.35`) when minimized.

- [ ] **Step 1: Implement**, install, restart Quickshell, check the journal.
- [ ] **Step 2: Behavior checks:** with no window over the dock it shows; drag a floating window over it → it slides out; move the pointer to the right edge → slides in; leave → slides out after ~600 ms; clicks pass through the hidden dock area to the window below; click/middle-click/cycle/restore-minimized as before; make a window fullscreen (Super+F or a game) and push the pointer to the right edge → the dock stays hidden (Review Focus 4).
- [ ] **Step 3: Visual check** against `dock-windows-v2.html` (dock B) and the dock in `desktop.html`.
- [ ] **Step 4: Memory** `desktop-mem akira-dock`.
- [ ] **Step 5: Stage** `Dock.qml` and the `CutPanel` change.

### Task 6: Window frames and hyprbars

**Files:**
- Create: `hypr/bin/build-hypr-plugins.sh`
- Create: `hypr/home/.config/hypr/decor.lua`
- Modify: `hypr/home/.config/hypr/hyprland.lua` (look-and-feel block; `require("decor")` next to the other requires)
- Modify: `~/Desktop/hyprland-migration.md` (one line under phase 4: how to rebuild plugins after a Hyprland update)

**Interfaces:**
- Produces: `~/.local/lib/hypr-plugins/hyprbars.so`; `build-hypr-plugins.sh` reused by plan 4 for hypr-dynamic-cursors.

Settings:
- `hyprland.lua`: `general.border_size = 2`, `col.active_border = "rgba(e0262bff)"`, `col.inactive_border = "rgba(2a2f3eff)"`; `decoration.rounding = 13`, `rounding_power = 1.0`. Leave gaps, blur, shadow and animations as they are.
- `build-hypr-plugins.sh`: clone or fetch `https://github.com/hyprwm/hyprland-plugins` into `~/.cache/hypr-plugins-src`; check out the newest tag matching the running major.minor (`hyprctl version -j | jq -r .tag` → `v0.57.*`, `git tag -l "v0.57.*" | sort -V | tail -1`); `make -C hyprbars`; install the `.so` to `~/.local/lib/hypr-plugins/`; print what it built. Fails loudly (non-zero) if no matching tag or the build fails; never touches the live session.
- `decor.lua`: if `~/.local/lib/hypr-plugins/hyprbars.so` is readable, `hl.plugin.load(path)` then `hl.config({ plugin = { hyprbars = {...} } })` with `bar_height = 24`, `bar_color = "rgb(12141b)"`, `["col.text"] = "rgb(6b7080)"`, `bar_text_font = "Chakra Petch"`, `bar_text_size = 10`, `bar_text_weight = "semibold"`, `bar_text_align = "left"`, `bar_part_of_window = true`, `bar_precedence_over_border = true`, `bar_padding = 14`, `bar_button_padding = 6`, `on_double_click = [[hyprctl dispatch 'hl.dsp.window.fullscreen({ mode = "maximized", action = "toggle" })']]`; buttons via `hl.plugin.hyprbars.add_button`: close (`bg rgb(e0262b)`, size 11, `hl.dsp.window.close()`), maximize (`bg rgb(3a3f50)`, size 11, the same fullscreen toggle).
  Rules (dynamic `hyprbars:*` effects): `no_bar = true` for `float = false`, for `fullscreen = true`, and for classes `^(brave-browser|brave-origin|google-chrome|zen|discord|steam|steam_app_.*|gamescope|.*\.exe)$` (adjust the class list after checking `hyprctl clients` for the real class names, and check Unity's); for focused windows `bar_color = "rgb(1d0a0c)"` and `title_color = "rgb(d9dce4)"` if the Lua `match` table supports a focus key — otherwise keep one bar color and note it in the report.

- [ ] **Step 1: Build** — `sh hypr/bin/build-hypr-plugins.sh` — Expected: `~/.local/lib/hypr-plugins/hyprbars.so` exists, built from tag `v0.57.0`.
- [ ] **Step 2: Write `decor.lua` and the `hyprland.lua` changes in the repo** (not installed yet).
- [ ] **Step 3: Nested test first** (the brainstorm spike method): copy the repo's `hypr/home/.config/hypr/` into a scratch dir, add a `monitor` rule for the nested output and `hl.on("hyprland.start")` that opens a floating kitty, a tiled kitty on workspace 3 and a fullscreen one; run `timeout 25 env -u HYPRLAND_INSTANCE_SIGNATURE Hyprland -c <scratch>/hyprland.lua &`, then `WAYLAND_DISPLAY=<its wayland-N> grim <shot>`. Expected: config loads without the red error overlay; the floating kitty has the bar (cut top corners, title left in Chakra Petch, two round buttons); the tiled and fullscreen ones have none (Review Focus 5). Fix and repeat until it holds. Confirm afterwards that the nested process is gone and only `wayland-1` remains.
- [ ] **Step 4: Ask the user before the first live load** (a plugin crash would end the session; they should save their work). Then `sh hypr/install.sh` and `hyprctl reload`.
- [ ] **Step 5: Live checks:** floating windows on workspaces 1-2 show bars; Super+Alt+T (tile toggle) removes them and toggling back restores them; double-click on a bar maximizes and double-click again restores (the CSD limitation must not apply here); close button closes; Brave/Discord/Steam show no hyprbars bar; a game (any Steam/Proton title) shows none; borders red/grey with cut corners on all windows. `hyprctl reload` twice → no duplicate buttons (if buttons duplicate on reload, guard `add_button` so it runs once per plugin load).
- [ ] **Step 6: Memory** `desktop-mem akira-frames` (Hyprland line).
- [ ] **Step 7: Write the rebuild note** in `~/Desktop/hyprland-migration.md` phase 4 (one line: after every Hyprland update run `sh ~/Workbench/05_Git_Repos/00_Personal/dotfiles/hypr/bin/build-hypr-plugins.sh`, then `hyprctl reload`; without it windows simply lose their bars).
- [ ] **Step 8: Stage** the script, `decor.lua`, `hyprland.lua`.

---

## After this plan

Report to the user: screenshots of bar, dock, frames; the four `desktop-mem` lines (baseline, bar, dock, frames); anything that fell back (Canvas instead of Shapes, opacity instead of grayscale, single bar color). Then write plan 2 (launcher + notifications) from the same spec.
