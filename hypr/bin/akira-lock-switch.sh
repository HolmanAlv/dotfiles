#!/bin/sh
# akira-lock-switch.sh on|off: picks the locker hypridle runs (lock binds go through `loginctl lock-session` -> hypridle).
#   on  = akira-lock (Quickshell), off = hyprlock (fallback, stays installed).
# Edits the repo's hypridle.conf lock_cmd, installs the config (install.sh) and restarts hypridle.
set -eu
R=$(dirname "$(readlink -f "$0")")/..
case "${1:-}" in
    on) CMD='pidof -x akira-lock || akira-lock' ;;
    off) CMD='pidof hyprlock || hyprlock' ;;
    *) echo "usage: $0 on|off" >&2; exit 2 ;;
esac
sed -i "s/^\([[:space:]]*lock_cmd = \).*/\1$CMD/" "$R/home/.config/hypr/hypridle.conf"
grep -q "lock_cmd = $CMD\$" "$R/home/.config/hypr/hypridle.conf"
sh "$R/install.sh"
pkill -x hypridle || true
hyprctl dispatch 'hl.dsp.exec_cmd("hypridle")'
echo "hypridle lock_cmd: $CMD"
