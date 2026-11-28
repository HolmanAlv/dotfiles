#!/bin/bash
# sddm-switch.sh: switch the display manager from plasmalogin to SDDM with the Akira theme.
# Run by the user as root:  pkexec bash <repo>/akira/bin/sddm-switch.sh
# Flags: --install-only = snapshot, packages, files and preflights, but no unit is touched.
# Never reboots. Log: /var/log/akira-sddm-switch.log. Backups: <file>.bak-YYYYMMDD.
# Everything that can fail is checked BEFORE the old display manager is disabled.
set -eu
ONLY=0
case "${1:-}" in "") ;; --install-only) ONLY=1 ;; *) echo "usage: $0 [--install-only]" >&2; exit 2 ;; esac
[ "$(id -u)" = 0 ] || { echo "run as root: pkexec bash $0" >&2; exit 1; }
exec > >(tee -a /var/log/akira-sddm-switch.log) 2>&1
echo "=== akira sddm switch $(date -Is) ==="

SYS="$(dirname "$(dirname "$(readlink -f "$0")")")/system"
DAY=$(date +%Y%m%d)
[ -d "$SYS/usr/share/sddm/themes/akira" ] || { echo "missing $SYS/usr/share/sddm/themes/akira" >&2; exit 1; }

# The display manager in use now (the display-manager.service alias), else the known name.
OLD=$(basename "$(readlink -f /etc/systemd/system/display-manager.service 2>/dev/null)" 2>/dev/null || true)
case $OLD in display-manager.service | sddm.service | *[!a-zA-Z0-9@._-]* | '') OLD=plasmalogin.service ;; esac
systemctl list-unit-files "$OLD" | grep -q "^$OLD" || { echo "unit $OLD not found: aborting" >&2; exit 1; }
echo "current display manager: $OLD"

SNAP=$(snapper -c root create -d "before akira sddm switch" --print-number)
echo "snapper snapshot: $SNAP"

pacman -S --needed --noconfirm sddm

# Preflight: X11 greeter needs Xorg, the Qt 6 greeter and QtQuick.Shapes; PAM is only checked.
command -v Xorg >/dev/null || { echo "Xorg missing (pacman -S xorg-server): aborting before the switch" >&2; exit 1; }
[ -x /usr/bin/sddm-greeter-qt6 ] || { echo "sddm-greeter-qt6 missing: aborting before the switch" >&2; exit 1; }
[ -d /usr/lib/qt6/qml/QtQuick/Shapes ] || { echo "QtQuick.Shapes missing: aborting before the switch" >&2; exit 1; }
fc-list | grep -qi "Noto Sans CJK JP" || echo "WARNING: Noto Sans CJK JP not installed: the Japanese line will use a fallback font"

# install <src under $SYS> as <dest> with mode; back up a differing existing file first.
put() {
    src=$SYS/$1; dest=$2; mode=$3
    if [ -e "$dest" ] && ! cmp -s "$src" "$dest" && [ ! -e "$dest.bak-$DAY" ]; then
        cp -a "$dest" "$dest.bak-$DAY"; echo "backup $dest.bak-$DAY"
    fi
    install -D -m "$mode" "$src" "$dest"; echo "installed $dest"
}
(cd "$SYS" && find usr/share/sddm/themes/akira usr/share/fonts/chakra-petch etc/sddm.conf.d -type f) |
while IFS= read -r f; do put "$f" "/$f" 644; done
put usr/share/sddm/scripts/Xsetup.akira /usr/share/sddm/scripts/Xsetup.akira 755   # the package-owned Xsetup is left alone
fc-cache -f

if [ -f /etc/pam.d/sddm ] && grep -q pam_gnome_keyring.so /etc/pam.d/sddm; then
    echo "PAM ok: /etc/pam.d/sddm has pam_gnome_keyring.so"
else
    echo "WARNING: /etc/pam.d/sddm missing or without pam_gnome_keyring.so: the keyring will not unlock at login. PAM not edited."
fi

grep -qx 'QtVersion=6' /usr/share/sddm/themes/akira/metadata.desktop || { echo "metadata.desktop lacks QtVersion=6: aborting before the switch" >&2; exit 1; }

if [ "$ONLY" = 1 ]; then
    echo
    echo "--install-only: no unit was changed. Test the theme from your session (opens a window):"
    echo "  sddm-greeter-qt6 --test-mode --theme /usr/share/sddm/themes/akira"
    echo "Then switch with: pkexec bash $0"
    exit 0
fi

# The switch: if enabling sddm fails, put the old manager back so a login screen always exists.
systemctl disable "$OLD"
if ! systemctl enable sddm.service; then
    systemctl enable "$OLD"; echo "enabling sddm failed: $OLD re-enabled, nothing changed" >&2; exit 1
fi
systemctl is-enabled sddm.service

cat <<MSG

Done. Nothing was restarted or rebooted. Reboot to test.
Rollback from a TTY (Ctrl+Alt+F3, log in), if the login screen is broken:
  sudo systemctl disable sddm.service && sudo systemctl enable $OLD && sudo reboot
Full system rollback (snapshot $SNAP):  sudo snapper -c root list ; sudo snapper -c root undochange $SNAP..0
Backups: *.bak-$DAY next to the replaced files. Log: /var/log/akira-sddm-switch.log
MSG
