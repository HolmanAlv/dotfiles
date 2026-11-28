#!/bin/sh
# install-system.sh: copies hypr/system into / as root (run with pkexec). Logs to /var/log/hyprland-migration.log.
# An existing file that differs is kept as <file>.bak-YYYYMMDD first.
# The SDDM theme, its conf and the Chakra Petch fonts are shared: akira/bin/sddm-switch.sh installs those.
set -eu
[ "$(id -u)" = 0 ] || { echo "run as root: pkexec sh $0" >&2; exit 1; }
R=$(dirname "$(readlink -f "$0")")
DAY=$(date +%Y%m%d)
LOG=/var/log/hyprland-migration.log
cd "$R/system"
find . -type f | sed 's|^\./||' | while IFS= read -r f; do
    if [ -e "/$f" ] && ! cmp -s "$f" "/$f"; then
        [ -e "/$f.bak-$DAY" ] || cp -a "/$f" "/$f.bak-$DAY"
    fi
    install -D -m 644 "$f" "/$f"
    echo "[$(date -Is)] installed /$f" | tee -a "$LOG"
done
