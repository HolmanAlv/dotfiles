# Akira rice, plan 3: lock screen and login screen — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Stage 7 of the spec: a Quickshell lock screen running as its own process (ready, not wired, user tests it), and an SDDM theme with a root script the user runs in the morning to switch from plasma-login-manager.

**Architecture:** The lock is a second Quickshell config `~/.config/quickshell/lock/shell.qml` that imports the shared `akira` module (`import "../akira"`), uses `WlSessionLock` + `PamContext` with the existing `/etc/pam.d/hyprlock` service, and exits after unlocking. The SDDM theme is plain QtQuick (no SddmComponents dependency) under `hypr/system/usr/share/sddm/themes/akira/`, previewed tonight with a mock harness in `qml6`, and installed by `hypr/bin/sddm-switch.sh` run through pkexec by the user.

**Tech Stack:** Quickshell 0.3.2 (`Quickshell.Wayland.WlSessionLock`, `Quickshell.Services.Pam`), SDDM 0.21 (X11 greeter, pulls `xorg-server`), qml6 for the preview, nested Hyprland for lock tests.

**Spec:** `docs/superpowers/specs/2026-11-24-akira-rice-design.md` (4.5, 5.6, 5.7). Depends on plan 1 (akira module, blurred wallpaper `~/Pictures/Wallpapers/akira-poster-dark-blur.png`).

## Global Constraints

- Same as plan 1's Global Constraints.
- The user is away: never lock the live session, never run pkexec/sudo, never change hypridle's `lock_cmd` or the lock binds. hyprlock stays the active lock until the user confirms the new one unlocks.
- Lock copy exactly: `SESSION SUSPENDED // LOCKED`, `セッション停止 // 認証待ち`, `HOST NITROCACHY // UPLINK HDMI-A-1`, `PROFILE // <profile>`, `OPERATOR // <USER>`, tab `AUTH // PASSPHRASE 認証`, `FAILED <n>`, `ENTER PASSPHRASE TO RESUME SESSION`, bottom `CAPS <ON|OFF>` (ON in amber), `KB <layout>`, `NET <WLAN|ETH|OFF>`, `PWR AC`.
- SDDM copy: `NETWATCH // NODE NITROCACHY`, `起動完了 // 認証待ち`, `SESSION // <name> ▾`, tab `WHOAMI // 01`, `USER 1/1`, buttons `REBOOT`, `SHUTDOWN`. No Windows button (spec 5.7).
- System changes only through `hypr/bin/sddm-switch.sh` (snapper snapshot first, `*.bak-YYYYMMDD` backups, log to `/var/log/akira-sddm-switch.log`, a printed rollback command).

## Review Focus

1. Wrong password, empty Enter, many failures in a row → stays locked, `FAILED n` counts, input clears, PAM never left hanging (nested test with typed input).
2. Outputs added/removed while locked (a Sunshine virtual screen connects) → every output covered, never an unlocked surface (nested test creating a headless output while locked).
3. The lock process is killed → Hyprland keeps the session locked (its own safety screen), never unlocks (nested test: `pkill -f lock/shell.qml`).
4. SDDM greeter on this machine shows on the external HDMI monitor, not the broken eDP panel (Xsetup `xrandr` rule; verified by the user after reboot — the script prints the check).
5. SDDM fails to start → the user can get back to plasma-login-manager from a TTY with one printed command (rollback block in the script's output and log).

---

### Task 1: Lock screen

**Files:**
- Create: `hypr/home/.config/quickshell/lock/shell.qml` (+ `LockSurface.qml` if it grows past ~200 lines)
- Create: `hypr/home/.local/bin/akira-lock` (wrapper: `exec qs -p ~/.config/quickshell/lock/shell.qml`, or `qs -c lock` if that resolves correctly with a default config present — check and use the one that works)
- Create: `hypr/bin/akira-lock-switch.sh on|off` (edits `hypr/home/.config/hypr/hypridle.conf` `lock_cmd` between `pidof hyprlock || hyprlock` and `pidof -x akira-lock || akira-lock`, then runs `install.sh` and restarts hypridle) — written and tested in a scratch copy, NOT run with `on` tonight
- Modify: `hypr/home/.config/quickshell/akira/logic.js` + tests (`maskCells`, `capsText`)

**Interfaces:**
- Consumes: `Theme`, `CutPanel`, `Tag` (plan 1).
- Produces: `maskCells(len: int, max: int = 16) -> {filled: int, total: int}` (total = max(12, min(max, len))); `capsText(on: bool) -> "CAPS ON" | "CAPS OFF"`.

Layout per spec 5.6 and mockup `lock.html` (poster variant): background `Image` of `akira-poster-dark-blur.png` (cover) + radial vignette; elements positioned in screen-relative units so it works on 2560x1440 and on small virtual screens. Clock `HH:MM` Chakra Petch bold ~11 % of screen width with fixed-width digits, seconds in `Theme.red`. Password box = `CutPanel { tab: "AUTH // PASSPHRASE 認証"; tabRight: "FAILED " + failures; borderColor: "#99e0262b" }` with cells from `maskCells`; filled cells red outline + red dot; hidden `TextInput` with `echoMode: TextInput.Password` holds the text. Enter starts `PamContext { config: "hyprlock" }` (reuse hyprlock's PAM service; no root); on success `lock.locked = false` then `Qt.quit()`; on failure clear input, `failures++`, shake the box 3 × 6 px (one 300 ms animation). Caps Lock state: read via `Quickshell.Hyprland` keyboard info (`hyprctl devices -j` main keyboard `capsLock` as a fallback through `Process`); layout from the same. Network from `Quickshell.Networking` (as the bar). One `WlSessionLockSurface` per screen (the lock's `surface` component handles it).

- [ ] **Step 1: Failing tests** `maskCells(0) → {filled:0,total:12}`, `maskCells(5) → {5,12}`, `maskCells(20) → {16,16}`, `capsText(true) === "CAPS ON"`; run `node --test hypr/tests/*.test.mjs` → FAIL; implement → PASS.
- [ ] **Step 2: Implement** the lock config and `akira-lock`; install.
- [ ] **Step 3: Nested tests** (method from plan 1 Task 6 Step 3): start a nested Hyprland, run the lock inside it (`WAYLAND_DISPLAY=<nested> akira-lock &`), screenshot it with `WAYLAND_DISPLAY=<nested> grim`; compare with `lock.html` (poster variant). Type a wrong password into the nested session with a virtual keyboard (`wtype` is not installed: use `hyprctl -i <nested instance> dispatch` `sendshortcut`/`sendkeystate`, or a tiny Python `wl_keyboard`-free approach such as `ydotool` if present; if no input path exists, test the PAM failure path by temporarily wiring a debug-only `Component.onCompleted` that submits a known-wrong string, then remove it) → `FAILED 1`, still locked (Review Focus 1). Create a headless output in the nested instance while locked → it gets a lock surface (Review Focus 2). Kill the lock process → nested Hyprland shows its own locked/crash screen, not the desktop (Review Focus 3). Clean up the nested instance.
- [ ] **Step 4: Write `akira-lock-switch.sh`**, test `on` then `off` against a scratch copy of the config dir (`HOME=<scratch>`), confirm the diff is exactly the `lock_cmd` line; leave the real config on hyprlock.
- [ ] **Step 5:** `desktop-mem akira-lock` is not needed (process only runs while locked); record the lock process PSS from the nested run instead.
- [ ] **Step 6: Commit.**

### Task 2: SDDM theme and morning switch script

**Files:**
- Create: `hypr/system/usr/share/sddm/themes/akira/` — `Main.qml`, `metadata.desktop` (`Theme-API=2.0`, `MainScript=Main.qml`, `ConfigFile=theme.conf`), `theme.conf` (`background=background.png`), `background.png` (copy of `akira-poster-dark-blur.png`), fonts are system fonts (Chakra Petch must be installed system-wide for the greeter: copy the four TTFs + OFL to `hypr/system/usr/share/fonts/chakra-petch/`)
- Create: `hypr/system/etc/sddm.conf.d/10-akira.conf` (`[Theme] Current=akira`, `[General] DisplayServer=x11`, `[X11] DisplayCommand=/usr/share/sddm/scripts/Xsetup` default) and `hypr/system/usr/share/sddm/scripts/Xsetup.akira` → installed as an Xsetup that turns the internal panel off (`xrandr --output <eDP name> --off` for every connected output whose name starts with `eDP`, and `--primary` on the HDMI one)
- Create: `hypr/tests/sddm-preview/Preview.qml` (mock `sddm`, `userModel`, `sessionModel`, `config`, `keyboard` objects + `Loader { source: <theme Main.qml> }`)
- Create: `hypr/bin/sddm-switch.sh` (run by the user: `pkexec bash hypr/bin/sddm-switch.sh`)

**Interfaces:**
- Consumes: SDDM theme API: context objects `sddm` (`login(user, password, sessionIndex)`, `reboot()`, `powerOff()`, signals `loginFailed()`, `loginSucceeded()`), `userModel` (roles `name`, `realName`, `icon`; `lastUser`), `sessionModel` (roles `name`, `file`; `lastIndex`), `config` (theme.conf keys), `keyboard` (`capsLock`, `layouts`, `currentLayout`).
- Produces: nothing for later tasks.

Layout per spec 5.7 and the SDDM mockup in `lock.html`: same visual language as the lock (copy the needed visuals; SDDM cannot import the Quickshell `akira` module, so re-create `CutPanel`/`Tag` as small local components inside the theme folder — a deliberate, documented duplication), session selector top-right cycling `sessionModel` (default Hyprland via uwsm when present), the single user preselected, password cells, Enter = `sddm.login`, `loginFailed` → `FAILED n` + shake, buttons REBOOT / SHUTDOWN outlined in `Theme.red`.

`sddm-switch.sh` (as root, `set -eu`, logs everything with `exec > >(tee -a /var/log/akira-sddm-switch.log) 2>&1`): refuse unless run as root; `snapper -c root create -d "before akira sddm switch"`; `pacman -S --needed --noconfirm sddm`; copy theme, fonts, conf, Xsetup with backups of anything it replaces (`*.bak-YYYYMMDD`); `fc-cache -f`; verify `/etc/pam.d/sddm` contains `pam_gnome_keyring.so` (print a warning if not; do not edit PAM); `systemctl disable plasma-login-manager.service` (check the unit name with `systemctl list-unit-files | grep -i login` first and use the real one); `systemctl enable sddm.service`; print the rollback command (`systemctl disable sddm && systemctl enable <old unit>` + `snapper` rollback hint) and "reboot to test". Never reboots by itself.

- [ ] **Step 1: Preview harness first:** `Preview.qml` with mocks; `QT_QUICK_BACKEND=software qml6 hypr/tests/sddm-preview/Preview.qml &`, screenshot with `grim`, kill. Expected: before the theme exists the Loader errors (RED).
- [ ] **Step 2: Implement the theme**; re-run the preview: no QML errors, matches the mockup; typing + Enter calls the mock `login` (log a line), the mock emitting `loginFailed` shows `FAILED 1` and shakes.
- [ ] **Step 3: Write `sddm-switch.sh`**; check it with `bash -n` and `shellcheck` if installed; dry-read it once more for anything irreversible; do NOT run it.
- [ ] **Step 4: Add the morning instructions** to `~/Desktop/hyprland-migration.md` phase 4 (how to run the switch, how to roll back from a TTY).
- [ ] **Step 5: Commit.**
