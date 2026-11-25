#!/bin/sh
# colors-check.sh: Akira colors applied to kitty, starship, KDE scheme, GTK and Mousepad.
f=0
chk() { [ "$2" = "$3" ] && echo "ok   $1" || { echo "FAIL $1 (got '$2', want '$3')"; f=1; }; }
KP='from kitty.config import load_config as L; c=L("'$HOME'/.config/kitty/kitty.conf").background; print("#%02x%02x%02x" % (c.red, c.green, c.blue))'
chk kitty-bg "$(kitty +runpy "$KP" 2>&1 | tail -1)" "#0b0c11"
chk starship-palette "$(starship print-config palette 2>&1 | sed -n 's/^palette = "\(.*\)"/\1/p')" "akira"
chk kde-scheme "$(kreadconfig6 --group General --key ColorScheme)" "Akira"
grep -q "#e0262b" ~/.config/gtk-3.0/colors.css && echo "ok   gtk3-colors" || { echo "FAIL gtk3-colors"; f=1; }
grep -q "#e0262b" ~/.config/gtk-4.0/colors.css && echo "ok   gtk4-colors" || { echo "FAIL gtk4-colors"; f=1; }
chk mousepad "$(gsettings get org.xfce.mousepad.preferences.view color-scheme)" "'akira'"
exit $f
