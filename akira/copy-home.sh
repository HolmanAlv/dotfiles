#!/bin/sh
# copy-home.sh DIR: copies DIR (a home/ tree) into $HOME. Safe to repeat. Used by kde/install.sh and hypr/install.sh.
# An existing file that differs is kept as <file>.bak-YYYYMMDD first. Files are copied, nothing points to the repo.
set -eu
DAY=$(date +%Y%m%d)
cd "$1"
find . -type f | sed 's|^\./||' | while IFS= read -r f; do
    cmp -s "$f" "$HOME/$f" 2>/dev/null && continue # unchanged: don't touch (keeps mtimes, no systemd reload warnings)
    if [ -e "$HOME/$f" ]; then
        [ -e "$HOME/$f.bak-$DAY" ] || cp -a "$HOME/$f" "$HOME/$f.bak-$DAY"
    fi
    mkdir -p "$HOME/$(dirname "$f")"
    cp "$f" "$HOME/$f"
    echo "installed ~/$f"
done
