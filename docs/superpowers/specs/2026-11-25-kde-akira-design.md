# KDE Plasma + Akira: design (replaces the Hyprland migration)

Date: 2026-11-25. Supersedes the Hyprland target of `~/Desktop/hyprland-migration.md`; reuses its inventory and the Akira rice from branch `akira-rice`.

## Intent

The user moved to Hyprland to get a unique, non-Windows-looking desktop (Akira rice). After building it, they prefer to stay on **KDE Plasma**, because managing windows with the mouse is easier there, and bring over what they liked from Hyprland:
- the **per-window tiling toggle** (Super+T),
- **rofi** as the launcher instead of KRunner,
- the **Quickshell top bar** (Akira look) instead of Plasma's panel.

Plus a phase that trims Plasma's background services and memory.

## Goals
- Plasma (KWin, Wayland) as the only daily session, with the Akira look: colors, fonts, wallpaper, Quickshell bar, Akira-colored dock and window decorations, SDDM theme.
- Clear list of which programs change and which stay.
- An optimization phase measured with `~/.local/bin/desktop-mem` (PSS) against the existing baselines: Plasma 567 MB, Hyprland 437 MB desktop-specific (2026-11-24).

## Non-goals
- Film grain shader (dropped by the user).
- Rebuilding Plasma features that already exist (shake cursor, title bars, night light, screenshots, power, network/BT applets).
- Copies of the Quickshell dock, Alt+Tab, lock and notification bell.

## Anti-goals
- Breaking what works today: Sunshine ×3 (main kms+NVENC, tablet, third), input-leap, Discord global shortcuts, gnome-keyring secrets, phone-as-screen over USB.
- Removing anything (Hyprland packages, Plasma services) without the user's yes, one by one.

## Constraints
- Plasma 6.8 on Wayland only (X11 session is gone in 6.8): X11-only tools (Plank, Latte) are out.
- KWin does not offer wlroots protocols that Quickshell's Hyprland/wlr modules use (foreign toplevel management, Hyprland IPC). Quickshell layer-shell surfaces work; workspaces must come from Plasma's virtual desktops (KWin D-Bus or `org_kde_plasma_virtual_desktop`), as Noctalia and caelestia-dots-kde do.
- Machine rules from `~/.claude/CLAUDE.md`: snapper snapshot before system changes, `*.bak-YYYYMMDD`, root via `pkexec`, verify after changes.
- `quickshell.service` today has `ConditionEnvironment=XDG_CURRENT_DESKTOP=Hyprland`. `~/.local/share/dbus-1/services/fr.emersion.mako.service` points `org.freedesktop.Notifications` to `/bin/false` (harmless on Plasma: plasmashell owns the name directly; check that notifications still show).

## Approaches (decided)
**Bar**
- **A. Quickshell bar on top of Plasma (picked).** Keeps the Akira bar the user likes. Plasma keeps wallpaper, notifications and the dock. The Hyprland-specific parts are rewritten for KWin.
- B. Plasma panel with an Akira Plasma theme: native and update-proof, but not the same bar; custom sensors/menus become plasmoids. Rejected: the user prefers the Quickshell bar.
- C. Port the bar into custom plasmoids: same look as A, much more work. Dropped.

**Dock**
- **Plasma panel as dock (picked):** vertical, right edge, icons-only task manager, "dodge windows" visibility. It is the behavior the Quickshell dock copied, with open windows, minimize/restore and previews built in. Akira colors via the Plasma theme/color scheme.
- Quickshell dock: needs a KWin script bridge for the window list and actions; most fragile piece. Rejected.
- Plank: X11 only. Crystal Dock: only worth it for a parabolic zoom. Rejected.

## Programs

| Leaves (Hyprland session pieces) | Plasma piece that takes over |
|---|---|
| hyprlock, hypridle | kscreenlocker + powerdevil (lock at 6 h, screen off at 6 h, never suspend: same values as before) |
| hyprsunset | Night Light 2900 K |
| hyprpaper | Plasma wallpaper (Akira) |
| cliphist | Klipper (KWin lacks the data-control protocol cliphist needs) |
| grim + slurp + satty | Spectacle (Print = full, Meta+Shift+S = region) |
| nwg-displays, nwg-look | KScreen, KDE GTK settings |
| nm-applet, blueman, mako / Quickshell notifications, wlogout / Quickshell power menu | Plasma applets, Plasma notifications, Plasma logout screen |
| hyprpolkitagent, xdg-desktop-portal-hyprland, uwsm | polkit-kde-agent, xdg-desktop-portal-kde, Plasma's own systemd startup |
| hyprbars, hypr-dynamic-cursors | KWin decorations, Plasma's shake cursor |
| Quickshell dock, Quickshell Alt+Tab | Plasma panel dock, KWin task switcher |

**Stay:** Quickshell (bar only), rofi (launcher, Super+Space, Akira rofi palette from `akira-rice`), kitty (only terminal), Mousepad (Kate stays out), gnome-keyring as the secret store (KWallet disabled in the optimization phase), Dolphin and the KDE apps, Sunshine ×3, input-leap, power-profiles-daemon, Akira colors for kitty/starship/GTK/KDE/Mousepad (`hypr/bin/apply-akira-colors.sh`), Akira SDDM theme (`hypr/bin/sddm-switch.sh`), fonts, wallpaper.

**Removed at the end (each confirmed):** Hyprland and its helpers (list in section 2 of the Hyprland plan), hyprbars/dynamic-cursors build output, the Hyprland-only Quickshell files, the KWin `tiling` (golden spiral) script if Krohnkite replaces it.

## How it gets built (phases)
0. **Prepare:** snapper snapshot; back up current Plasma config (as in the Hyprland phase 0); new dotfiles branch from `akira-rice`.
1. **Tiling:** in the user's own KWin script `~/.local/share/kwin/scripts/tiling`, replace the golden spiral with Hyprland-style dwindle (user's request 2026-11-26: each new window splits the focused one along its longer side, 50/50; a closed window's sibling takes its space) and add Meta+T = tile/untile only the active window. Krohnkite dropped: the existing script already does the tiling, the toggle is a small addition, no new dependency.
2. **Base Plasma session:** undo Hyprland-only leftovers that affect Plasma (theme-terminal launcher points to removed Alacritty → kitty as default terminal; check notifications despite the mako override), shortcuts carried over from section 4 of the Hyprland plan where they make sense in KWin, rofi on Super+Space, Spectacle shortcuts, mouse extra buttons, NumLock on.
3. **Quickshell bar on KWin:** separate config (`qs -c akira-kde`) so the Hyprland session keeps working while it exists. Rewrite: workspaces → Plasma virtual desktops; tray and status menus without Hyprland calls; bell removed. `quickshell.service` runs under KDE. Hide the Plasma top panel; reserve the bar's space.
4. **Akira look on Plasma:** dock panel pinned apps taken from the `pinned` list in `Dock.qml`; Plasma theme/colors for the dock panel and applets, window decoration with the Akira scheme (red focused title as in hyprbars), cursor, icons, SDDM switch, stock lock screen with Akira wallpaper, Thumbnail Grid Alt+Tab with Akira colors.
5. **Optimization (measured):** baseline `desktop-mem` on a fresh login, then one change at a time, each kept only if it doesn't break something the user uses: Baloo off, unused kded modules, XDG autostart entries, KWallet disabled (gnome-keyring keeps the secrets), Discover/update notifiers (arch-update-tray stays), unused KRunner plugins (rofi replaces KRunner), heavy KWin effects (blur, wobbly) off, KWin "allow tearing" for fullscreen games, plasma-systemmonitor's ksystemstats on demand only. Background services from the Hyprland plan's phase 5 list are asked one by one. Final reading against 567 / 437 MB.
6. **Remove Hyprland:** after a week on Plasma with Hyprland unused; snapshot first; each package confirmed.

## Decisions (the user's, 2026-11-25)
1. **All desktops floating** (no fixed tiling desktops).
2. **Tiling:** Hyprland-style dwindle instead of the golden spiral (user), per-window toggle Meta+T, both in the user's own KWin `tiling` script (replaces the Krohnkite spike).
3. **Lock screen:** stock Plasma lock with Akira wallpaper and colors (the user rarely sees it). No custom lockscreen QML.
4. **Alt+Tab:** native Thumbnail Grid with Akira colors.
5. **Notification bell:** removed from the bar. Plasma's Notifications applet stays in the system tray of the Plasma top panel hidden under the bar (see below): Plasma only shows notification popups while that applet exists in some panel, and it carries the history. Popups show top right (`plasmanotifyrc [Notifications] PopupPosition=TopRight`, user 2026-11-26), below the Quickshell bar.
6. **Third Sunshine screen** goes back to software x264 on Plasma (NVENC only worked with Hyprland's wlr capture) and the KWin Discord 320x240 share bug returns: accepted as a loss.

**Plasma top panel under the bar (user 2026-11-26: KDE popups for Wi-Fi, Bluetooth, media, brightness and the calendar):** panel 924 moved to the top, 34 px = bar height, always visible (it reserves the space; the bar uses ExclusionMode.Ignore). It keeps the system tray (so the Notifications applet and popups live there, not in the dock) and the Neon Clock centered between two Plasma panel spacers. Bar icons toggle those applets with kglobalaccel `invokeShortcut "activate widget <id>"` (hidden keys Meta+Ctrl+Alt+Shift+F5..F9). Both are in KWin's Above layer; the `tiling` KWin script raises the bar whenever a dock window maps (login, plasmashell restart). The task manager moved to the right dock (panel 950). Desktops: one row (Rows=1), Meta+Ctrl+Up/Down = previous/next.

## Left to the builder
- Exact KWin D-Bus/protocol used for virtual desktops in Quickshell.
- How the Plasma top panel is hidden and how the bar reserves space (exclusive zone).
- Order of optimization steps and which kded modules are safe to disable.
- File layout inside dotfiles (proposed: `kde/` for Plasma config, `hypr/home/.config/quickshell` copied into an `akira-kde` config).
