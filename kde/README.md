# Akira on Plasma

The Akira look (black, neon red, chamfered corners, Chakra Petch) on KDE Plasma 6.8, Wayland: a Quickshell top bar and launcher over a stock Plasma with its dock, notifications and KWin. The maintained desktop of NITROCACHY (CachyOS, NVIDIA, 2560x1440). The repo's root `install.sh` is for the Dell: never run it here.

Shared Akira pieces (colors, fonts, kitty, prompt, SDDM greeter) live in [`akira/`](../akira/README.md). Extras: [`hypr/`](../hypr/README.md) (Akira on Hyprland) and [`neon-ninja/`](../neon-ninja/README.md) (the previous Plasma theme).

## Use

| To | Run |
|---|---|
| Packages (once) | `sudo pacman -S --needed quickshell kitty starship rofi papirus-icon-theme noto-fonts-cjk python-fonttools imagemagick playerctl udisks2 libnotify` and from the AUR `darkly kwin-effects-geometry-change xcursor-simp1e-tokyo-night` |
| Install and apply | `sh kde/install.sh`, then log out and back in |
| Login screen (root) | `pkexec bash "$PWD/akira/bin/sddm-switch.sh"` (SDDM, Akira greeter, Plasma as default session) |
| Colors only (GTK too) | `sh akira/bin/apply-akira-colors.sh` |

`install.sh` copies files (no symlinks into the repo) and keeps anything it replaces as `<file>.bak-YYYYMMDD`. Akira is not a global theme: no `plasma-apply-lookandfeel`, whose `--resetLayout` would replace the bar and dock. The look-and-feel package `org.holman.akira` holds the splash and `contents/defaults`: Plasma rebuilds `~/.config/kdedefaults` from it at every login, and without it icons, Qt style and cursor fall back to Breeze. Wallpapers (`~/Pictures/Wallpapers/Akira.jpg`, `akira-poster-*.png`) are not in the repo; `akira/bin/make-akira-wallpaper.sh` makes the poster ones.

## What is what

| Piece | Where |
|---|---|
| Top bar, launcher (Meta, Meta+Space), power menu (bar button before the tray arrow), popups (Wi-Fi, audio, brightness, battery, media, drives, tray) | `home/.config/quickshell-kde`, run by `quickshell-kde.service` |
| Plasma style "Square": popups and panels with the chamfered corner and red marks | `make-square-theme.py` → `home/.local/share/plasma/desktoptheme/Square` |
| Window decoration "Akira" (Aurorae): chamfered title bar, red top line, line buttons | `make-aurorae-theme.py` → `home/.local/share/aurorae/themes/Akira` |
| Dock, desktop (no icons) | `home/.config/plasma-org.kde.plasma.desktop-appletsrc`, `plasmashellrc` |
| Tiling (Hyprland-style dwindle, KWin script) | `home/.local/share/kwin/scripts/tiling` |
| Icons Zafiro-Red, fonts M PLUS 1 Neon / Moralerspace Neon | `make-icons.py`, `make-fonts.py` (run by `install.sh`) |
| Splash | `home/.local/share/plasma/look-and-feel/org.holman.akira`; try it with `ksplashqml --test` |
| Lighter session (masked services, kded modules off), measurements | [`OPTIMIZE.md`](OPTIMIZE.md), `home/.config/kded5rc` |
| Sunshine stops and starts with the session | `home/.config/systemd/user/*.service.d/session.conf` |

## Shortcuts

| Key | Action |
|---|---|
| Meta | Akira launcher (`akira-launcher`; rofi if Quickshell is down) |
| Meta+Space, Alt+F1 / Meta+R, Alt+F2 | rofi apps / rofi run |
| Ctrl+Alt+Del, Meta+X | Akira power menu (lock, suspend, log out, reboot, shut down); falls back to Plasma's dialog |
| Ctrl+Alt+T | kitty |
| Alt+Q, Alt+F4 | Close the window |
| Alt+Tab, Meta+Tab | Window switcher (thumbnail grid) |
| Meta+T | Tile or float the active window |
| Meta+Alt+T | Tile every window of this desktop; again: back to floating |
| Meta+Ctrl+H/J/K/L, +Shift | Focus / swap left, down, up, right |
| Meta+Ctrl+Return | The active window changes places with the first one |
| Meta+Ctrl+Alt+arrows | Move the window's edge 40 px; outside tiling, up maximizes |
| Ctrl+Shift+Esc | System Monitor |

Tiled windows have 2 px gaps and no title bars; a window the user maximizes stays out until Meta+Alt+T takes it in. Dialogs, fullscreen and all-desktops windows stay out. Focus follows the mouse over tiled windows.

## Changing one thing

| What | Where | Then |
|---|---|---|
| Bar, popups, launcher | `home/.config/quickshell-kde` | copy to `~/.config/quickshell-kde` (Quickshell reloads on save) |
| Popup and panel corners, colors | `make-square-theme.py` | run it, `sh kde/install.sh` |
| Title bar | `make-aurorae-theme.py` | run it, `sh kde/install.sh` |
| Colors of everything | `akira/home/.local/share/color-schemes/Akira.colors` | `sh akira/bin/apply-akira-colors.sh` |
| Shortcuts | System Settings, then copy `~/.config/kglobalshortcutsrc` here | |

## Known limits

- KWin keeps the shortcuts in memory and writes `kglobalshortcutsrc` from it: a copied file only counts after a new login.
- Plasma 6.8's logout dialog cannot be themed (it only loads the shell package), hence the Quickshell power menu.
- A Quickshell popup that changes height while open disappears, so popups have fixed heights (`DevicesMenu` shows 4 rows).
- Darkly is compiled: after some Plasma or Qt updates it may need `paru -S darkly`.

## Checks

- `node kde/tests/quickshell-logic.test.mjs`: the bar's pure logic (`akira/logic.js`).
- `node kde/home/.local/share/kwin/scripts/tiling/contents/code/main.js` and `test-kwin.js`: the dwindle tree, and the script against a fake KWin.
- `sh akira/tests/colors-check.sh`, `sh akira/tests/assets-check.sh`: GTK colors from Akira.colors, fonts and wallpapers.
- Throwaway install: `env -i PATH=$PATH HOME=$(mktemp -d) NO_SESSION=1 sh kde/install.sh`, then compare with `~`.
