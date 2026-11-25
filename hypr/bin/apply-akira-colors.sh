#!/bin/sh
# apply-akira-colors.sh: select the Akira KDE color scheme (kde-gtk-config regenerates the
# GTK colors.css from it) and the Mousepad scheme. Safe to repeat. Run `sh hypr/install.sh` first.
set -eu
plasma-apply-colorscheme Akira
# GTK: kde-gtk-config doesn't rewrite colors.css here, so remap the Breeze/NeonNinja values
# in place (a no-op once remapped). Per-name rules first, then the plain value map.
for g in 3 4; do
    f="$HOME/.config/gtk-$g.0/colors.css"
    [ -f "$f" ] || continue
    sed -i \
        -e 's/^\(@define-color link_color_breeze \).*/\1#3fd0d8;/' \
        -e 's/^\(@define-color link_visited_color_breeze \).*/\1#c24a9c;/' \
        -e 's/^\(@define-color \(content_view_bg\|theme_base_color\)_breeze \).*/\1#07080c;/' \
        -e 's/#0b0b10/#0d0f15/g;s/#d5d6e0/#d9dce4/g;s/#ff2e4d/#e0262b/g;s/#c8203c/#e0262b/g' \
        -e 's/#ff6b6b/#e0262b/g;s/#e0af68/#f0a040/g;s/#9ece6a/#5fa096/g;s/#bb9af7/#c24a9c/g' \
        -e 's/#44454b/#4a4f60/g;s/#56565f/#5a5f70/g;s/#15151b/#111319/g;s/#602f3f/#5c0709/g' \
        -e 's/#4e2c30/#3a1012/g;s/#4b0e19/#5c0709/g;s/#473b30/#4a3a22/g;s/#374330/#2a4440/g' \
        -e 's/#33343a/#1d2130/g;s/#2b2b36/#252a3a/g;s/#1f1f25/#161924/g;s/#1e1e27/#1d2130/g' \
        -e 's/#3c3c44/#2a2f3e/g;s/#16161d/#0b0c11/g' "$f"
done
gsettings set org.xfce.mousepad.preferences.view color-scheme akira
