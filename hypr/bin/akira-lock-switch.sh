#!/bin/sh
# akira-lock-switch.sh on|off: picks the locker hypridle runs (lock binds go through `loginctl lock-session` -> hypridle).
#   on  = akira-lock (Quickshell), off = hyprlock (fallback, stays installed).
#   on also sets misc.allow_session_lock_restore = true in hyprland.lua (a new locker may replace a crashed one, so
#   akira-lock's hyprlock fallback always works); off removes it again.
# Edits the repo's hypridle.conf lock_cmd, installs the config (install.sh), reloads Hyprland and restarts hypridle.
# Note: install.sh installs ALL pending changes under hypr/home, not only hypridle.conf.
set -eu
R=$(dirname "$(readlink -f "$0")")/..
case "${1:-}" in
    on) CMD='pidof -x akira-lock || akira-lock' ;;
    off) CMD='pidof hyprlock || hyprlock' ;;
    *) echo "usage: $0 on|off" >&2; exit 2 ;;
esac
L="$R/home/.config/hypr/hyprland.lua"
# Checked before any edit, so a failed `on` changes nothing.
[ "$1" = off ] || grep -q '^    misc = {$' "$L" || { echo "misc block not found in $L: nothing changed" >&2; exit 1; }
sed -i "s/^\([[:space:]]*lock_cmd = \).*/\1$CMD/" "$R/home/.config/hypr/hypridle.conf"
grep -q "lock_cmd = $CMD\$" "$R/home/.config/hypr/hypridle.conf"
sed -i '/allow_session_lock_restore = true/d' "$L"
if [ "$1" = on ]; then
    sed -i 's/^    misc = {$/&\n        allow_session_lock_restore = true, -- akira-lock-switch.sh on: a new locker may replace a crashed one/' "$L"
    grep -q "allow_session_lock_restore = true" "$L"
fi
sh "$R/install.sh"
hyprctl reload >/dev/null   # allow_session_lock_restore applies now, not at the next login
pkill -x hypridle || true
hyprctl dispatch 'hl.dsp.exec_cmd("hypridle")' || setsid -f hypridle >/dev/null 2>&1
sleep 1
pidof hypridle >/dev/null || { echo "WARNING: hypridle is NOT running: no idle/sleep lock. Start it: hypridle &" >&2; exit 1; }
echo "hypridle lock_cmd: $CMD"
