# Akira rice, plan 2: launcher and notifications — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stages 5-6 of the spec: an own Quickshell launcher replacing `rofi -show drun`, and Quickshell as the notification server replacing mako, with the bell icon in the bar.

**Architecture:** Both live in the main Quickshell config and reuse the `akira` module from plan 1 (`Theme`, `CutPanel`, `Tag`, `Icon`, `Logic`). The launcher is opened through `IpcHandler` (`qs ipc call launcher toggle`) from Hyprland binds. Notifications use `Quickshell.Services.Notifications.NotificationServer`; a small non-visual `NotificationCenter.qml` owns the list, history and do-not-disturb state that the popups and the bell read.

**Tech Stack:** Quickshell 0.3.2 (`Quickshell.Io.IpcHandler`, `Quickshell.Services.Notifications`, `DesktopEntries`, `HyprlandFocusGrab`), Hyprland 0.57.2 Lua binds, node tests for new logic.

**Spec:** `docs/superpowers/specs/2026-11-24-akira-rice-design.md` (5.4, 5.5, 9). Depends on plan 1 (`docs/superpowers/plans/2026-11-24-akira-rice-plan-1-look.md`) being complete.

## Global Constraints

- Same as plan 1's Global Constraints (English, palette, repo → `install.sh`, restart commands, `Virtual-` filter, no root, commit per task on branch `akira-rice`, `desktop-mem` per task, circuit breaker).
- Launcher and notifications appear only on `HDMI-A-1`.
- Notification parity with today's mako (`default-timeout=10000`, `ignore-timeout=1`): every notification expires after 10 s regardless of the app's requested timeout; notifications never take keyboard focus.
- Copy: launcher tab `RUN // 起動`; notification tab `NOTIF // <APP NAME UPPERCASE>`, right label `通知`.

## Review Focus

1. The launcher is toggled twice quickly or while already open → one window, toggles cleanly (IPC test in Task 1).
2. A query with no match, an empty query, or accented/uppercase input (`dolphin`, `DOLPH`, `músic`) → sensible results or an empty state, never an error (`rankApps` tests).
3. A burst of 10+ notifications (e.g. a script looping `notify-send`) → stack capped at 4 visible, the rest in history, nothing off-screen (Task 2 check).
4. Notifications with no icon, very long bodies, markup, or action buttons → no broken layout; actions invoke (Task 2 check with `notify-send -A`).
5. Quickshell restarts while notifications exist / mako's D-Bus activation file is still installed → the name `org.freedesktop.Notifications` ends up owned by Quickshell, not a revived mako (Task 2 check).

---

### Task 1: Launcher

**Files:**
- Modify: `hypr/home/.config/quickshell/akira/logic.js` (add `rankApps`, `foldText`)
- Modify: `hypr/tests/quickshell-logic.test.mjs`
- Create: `hypr/home/.config/quickshell/Launcher.qml`
- Modify: `hypr/home/.config/quickshell/shell.qml` (instantiate `Launcher` once, on the `HDMI-A-1` screen)
- Modify: `hypr/home/.config/quickshell/bar/` tag click (plan 1 Task 4 made it run rofi) → `launcher.toggle()` via the same IPC target or a shared object
- Modify: `hypr/home/.config/hypr/binds.lua` — `SUPER + space`, `ALT + F1`, `ALT + F3`, `CTRL + Escape` run `qs ipc call launcher toggle`; leave `rofi -show run` (Super+R, Alt+F2) and the clipboard picker (Super+V) on rofi (spec 9).
- Modify: `hypr/home/.config/rofi/config.rasi` — palette colors for the remaining rofi uses (square corners, `Theme` hex values, JetBrains Mono).

**Interfaces:**
- Consumes: `Theme`, `CutPanel`, `Icon` (plan 1 Task 3); dock's `launch(id)` convention: `Quickshell.execDetached(["uwsm","app","--", id + ".desktop"])`.
- Produces: `foldText(s: string) -> string` (lowercase, accents stripped via NFD + removal of combining marks); `rankApps(query: string, apps: {id, name, genericName, keywords: string[]}[]) -> same[]` — empty query returns apps sorted by name; otherwise keeps apps where the folded query is a prefix of a word in name (rank 0), a substring of name (rank 1), or a substring of genericName/keywords/id (rank 2); sorted by rank then name; max 50. `IpcHandler { target: "launcher"; function toggle(): void; function open(): void; function close(): void }`.

- [ ] **Step 1: Failing tests** for `foldText` (`foldText("Música") === "musica"`) and `rankApps` with a fixture of 4 apps (`Dolphin`/`org.kde.dolphin`, `Discord`, `Steam`, `Mousepad` with genericName `Text Editor`): `rankApps("", fx)` sorted by name; `rankApps("d", fx)[0].name === "Discord"` and `[1] === "Dolphin"`; `rankApps("DOLPH", fx).length === 1`; `rankApps("editor", fx)[0].name === "Mousepad"`; `rankApps("zzz", fx)` is `[]`. Run `node --test hypr/tests/` → FAIL.
- [ ] **Step 2: Implement** both functions → tests PASS.
- [ ] **Step 3: Implement `Launcher.qml`**: `PanelWindow` on `HDMI-A-1`, layer overlay, keyboard focus exclusive while open, transparent full-screen click-catcher that closes on click outside; centered `CutPanel { tab: "RUN // 起動"; tabRight: "<n> APPS" }` ~640x520; search `TextInput` (Chakra Petch 18 px, `Theme.fg`, cyan caret) with a `search` icon; list of results (icon 28 px dimmed `opacity 0.55` unless selected, name Chakra Petch 14 px, genericName dim 11 px); selected row background `#1fe0262b` with a 2 px `Theme.red` bar on the left. Keys: typing filters (`Logic.rankApps` over `DesktopEntries.applications.values` mapped to the shape above, skipping `noDisplay`), Up/Down/Tab move, Enter launches + closes, Escape closes, mouse click launches. Opening resets the query and selection.
- [ ] **Step 4: Wire binds and the tag**, update rofi theme, install, restart Quickshell, `hyprctl reload`.
- [ ] **Step 5: Checks:** `qs ipc call launcher toggle` opens/closes; calling it twice within 100 ms leaves it closed and the journal clean (Review Focus 1); Super+Space opens; type `dolph` + Enter starts Dolphin; Escape and outside click close; `músic`, `DOLPH`, `zzz` behave per tests; screenshot vs mockup style (tab, cut corners, dimmed icons). `desktop-mem akira-launcher`.
- [ ] **Step 6: Commit.**

### Task 2: Notifications

**Files:**
- Create: `hypr/home/.config/quickshell/NotificationCenter.qml` (non-visual: server, list, history, DND)
- Create: `hypr/home/.config/quickshell/NotificationPopups.qml` (popups on `HDMI-A-1`)
- Create: `hypr/home/.config/quickshell/bar/BellIcon.qml` + history popup
- Modify: `hypr/home/.config/quickshell/shell.qml`, `bar/StatusIcons.qml` (add the bell last), `hypr/home/.config/hypr/autostart.lua` (drop `app("mako")`), `hypr/home/.config/hypr/binds.lua` (any `makoctl` bind → `qs ipc call notifications dismissAll`)
- Delete from the repo: `hypr/home/.config/mako/config` (leave the installed copy alone; it is harmless)

**Interfaces:**
- Consumes: `Theme`, `CutPanel`, `Icon` (`bell`, `bell-dnd`).
- Produces: `NotificationCenter` with `popups: list` (live, max 4 shown), `history: list` (last 50), `unread: int`, `dnd: bool`, `dismissAll()`, `clearHistory()`, `markRead()`; `IpcHandler { target: "notifications"; function dismissAll(): void; function toggleDnd(): void }`.

Behavior: `NotificationServer` with `keepOnReload: true`, `actionsSupported: true`, `imageSupported: true`, `bodyMarkupSupported: true`, `persistenceSupported: true`; on `notification`: set `tracked = true`, add to history, `unread++`, and unless `dnd` show a popup that expires after exactly 10 000 ms (ignore `expireTimeout`; a timer per popup calls `expire()`), hovering pauses its timer. Popup = `CutPanel { tab: "NOTIF // " + appName.toUpperCase(); tabRight: "通知" }` 420 px wide, stacked top-right under the bar (8 px gap, newest on top, max 4), summary Chakra Petch 15 px, body system font 13 px (markup as Qt StyledText), app icon/image 32 px if present, action buttons as outlined `Theme.red` boxes; urgency critical → border `Theme.red`, else `Theme.line2`. Click on the body = default action if any, else dismiss. Bell (in `StatusIcons`, last): `bell` or `bell-dnd`, amber 5x5 square badge when `unread > 0`; click opens a history `CutPanel { brackets: "main" }` (list, "CLEAR" and "DND" outlined toggles), opening it calls `markRead()`; right click toggles DND.

- [ ] **Step 1: Stop mako for good in this session** after Quickshell owns the name: implement, install, `pkill -x mako; systemctl --user restart quickshell`; check `busctl --user status org.freedesktop.Notifications | grep -E "Comm|PID"` shows `qs` (Review Focus 5). If mako's D-Bus activation wins a race at login, add a user-level D-Bus service override `~/.local/share/dbus-1/services/fr.emersion.mako.service` with `Exec=/bin/false` in the repo (`hypr/home/.local/share/dbus-1/services/`).
- [ ] **Step 2: Checks:** `notify-send "Test" "hello"` shows a popup top-right on HDMI-A-1 with the tab, gone after 10 s (time it); `notify-send -t 0` and `-t 60000` also go after 10 s; `notify-send -u critical` red border; `notify-send -A ok=OK "Act" "click"` shows the button and the action prints `ok`; a loop of 12 `notify-send` → 4 visible, 12 in history, badge on the bell (Review Focus 3); long body (500 chars) wraps and the panel stays on screen; DND hides popups but history grows; `qs ipc call notifications dismissAll` clears popups; open a fullscreen window and send one: the popup shows over it without stealing focus (keyboard input stays in the fullscreen window).
- [ ] **Step 3:** `desktop-mem akira-notifications` (mako gone, qs line delta).
- [ ] **Step 4: Commit.**
