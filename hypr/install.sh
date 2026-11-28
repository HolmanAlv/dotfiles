#!/bin/sh
# install.sh: Akira on Hyprland (extra theme). Copies akira/home (shared Akira files) and hypr/home into $HOME. Safe to repeat.
# System files: pkexec sh hypr/install-system.sh (Hyprland), pkexec bash akira/bin/sddm-switch.sh (SDDM, shared).
set -eu
R=$(dirname "$(readlink -f "$0")")
sh "$R/../akira/copy-home.sh" "$R/../akira/home"
sh "$R/../akira/copy-home.sh" "$R/home"
