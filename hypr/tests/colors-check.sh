#!/bin/sh
# colors-check.sh: Akira colors applied to kitty, starship, KDE scheme, GTK and Mousepad.
f=0
chk() { [ "$2" = "$3" ] && echo "ok   $1" || { echo "FAIL $1 (got '$2', want '$3')"; f=1; }; }
KP='from kitty.config import load_config as L; c=L("'$HOME'/.config/kitty/kitty.conf").background; print("#%02x%02x%02x" % (c.red, c.green, c.blue))'
chk kitty-bg "$(kitty +runpy "$KP" 2>&1 | tail -1)" "#0b0c11"
chk starship-palette "$(starship print-config palette 2>&1 | sed -n 's/^palette = "\(.*\)"/\1/p')" "akira"
chk kde-scheme "$(kreadconfig6 --group General --key ColorScheme)" "Akira"
for g in 3 4; do
  for l in "theme_selected_bg_color_breeze #e0262b" "theme_base_color_breeze #07080c" "link_color_breeze #3fd0d8"; do
    grep -qx "@define-color ${l%% *} ${l##* };" ~/.config/gtk-$g.0/colors.css && echo "ok   gtk$g ${l%% *}" || { echo "FAIL gtk$g ${l%% *}"; f=1; }
  done
  n=$(grep -c '^@define-color' ~/.config/gtk-$g.0/colors.css); [ "$n" = 84 ] && echo "ok   gtk$g 84 names" || { echo "FAIL gtk$g names ($n)"; f=1; }
done
chk mousepad "$(gsettings get org.xfce.mousepad.preferences.view color-scheme)" "'akira'"
exit $f
