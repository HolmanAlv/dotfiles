# Akira (shared)

What every Akira desktop uses, installed by both [`kde/install.sh`](../kde/README.md) and [`hypr/install.sh`](../hypr/README.md).

| Piece | Where |
|---|---|
| Color scheme (KDE, and GTK 3/4 and Mousepad from it) | `home/.local/share/color-schemes/Akira.colors`, `bin/apply-akira-colors.sh` |
| Chakra Petch fonts, Japanese fallback | `home/.local/share/fonts/ChakraPetch`, `home/.config/fontconfig/conf.d/61-akira-cjk-jp.conf` |
| kitty, Starship prompt, rofi, default terminal | `home/.config/{kitty,starship.toml,rofi,environment.d}` |
| GtkSourceView style (Mousepad) | `home/.local/share/gtksourceview-4/styles/akira.xml` |
| Wallpapers from the poster | `bin/make-akira-wallpaper.sh` |
| SDDM greeter (X11, reverse PRIME to the HDMI monitor at 99.97 Hz, Plasma as default session) | `system/usr/share/sddm`, `system/etc/sddm.conf.d/10-akira.conf`, `system/usr/share/fonts/chakra-petch`, installed as root by `bin/sddm-switch.sh` |

`copy-home.sh DIR` is the installers' copier: it copies a `home/` tree into `$HOME`, keeping a replaced file as `<file>.bak-YYYYMMDD`.

## Checks

- `sh akira/tests/colors-check.sh`, `sh akira/tests/assets-check.sh`.
- Greeter preview: `QT_QUICK_BACKEND=software qml6 akira/tests/sddm-preview/Preview.qml`.
