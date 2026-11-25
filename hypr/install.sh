#!/bin/sh
# install.sh: copies hypr/home into $HOME. Safe to repeat.
# An existing file that differs is kept as <file>.bak-YYYYMMDD first. Files are copied, nothing points to the repo.
# System files (hypr/system) are installed separately as root: pkexec sh hypr/install-system.sh
set -eu
R=$(dirname "$(readlink -f "$0")")
DAY=$(date +%Y%m%d)
cd "$R/home"
find . -type f | sed 's|^\./||' | while IFS= read -r f; do
    cmp -s "$f" "$HOME/$f" 2>/dev/null && continue # unchanged: don't touch (keeps mtimes, no systemd reload warnings)
    if [ -e "$HOME/$f" ]; then
        [ -e "$HOME/$f.bak-$DAY" ] || cp -a "$HOME/$f" "$HOME/$f.bak-$DAY"
    fi
    mkdir -p "$HOME/$(dirname "$f")"
    cp "$f" "$HOME/$f"
    echo "installed ~/$f"
done
