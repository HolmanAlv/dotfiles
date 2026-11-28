# Akira on Hyprland (extra theme)

The first Akira desktop: Hyprland 0.57 (Lua config) + Quickshell bar, dock, launcher, switcher, notifications and lock screen. Frozen since 2026-11-28, when Akira moved to Plasma ([`kde/`](../kde/README.md)) and Hyprland was removed from NITROCACHY. It keeps working as a reference and can be installed again.

## Install

| Step | Run |
|---|---|
| Packages | `sudo pacman -S --needed hyprland uwsm xdg-desktop-portal-hyprland hyprpolkitagent hyprlock hypridle hyprsunset hyprpaper mako cliphist grim slurp satty wlogout quickshell kitty rofi playerctl` |
| Home files (shared Akira files too) | `sh hypr/install.sh` |
| System files (logind power keys) | `pkexec sh "$PWD/hypr/install-system.sh"` |
| Login screen (shared with KDE) | `pkexec bash "$PWD/akira/bin/sddm-switch.sh"`; pick the Hyprland session in the greeter |
| Title bars and shake-to-find plugins | `sh hypr/bin/build-hypr-plugins.sh` |
| Lock with hyprlock or the Quickshell lock | `sh hypr/bin/akira-lock-switch.sh` |

`quickshell.service` (in `home/.config/systemd/user`) starts the shell inside the Hyprland session only.

## Checks

- `node hypr/tests/quickshell-logic.test.mjs`: the shell's pure logic.
- `hypr/tests/preview`: the shell in a window, `QT_QUICK_BACKEND=software qs -p hypr/tests/preview`.

The Quickshell `akira/` library here and the one in `kde/home/.config/quickshell-kde/akira` started as one copy; fixes after 2026-11-28 went only to the KDE one.
