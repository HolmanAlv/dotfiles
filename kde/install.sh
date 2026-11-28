#!/bin/sh
# install.sh: Akira on Plasma 6 (Wayland). Copies akira/home and kde/home into $HOME and applies the settings. Safe to repeat.
# Akira is not a global theme: nothing here runs plasma-apply-lookandfeel (that would reset the layout).
# Changed files are kept as <file>.bak-YYYYMMDD. Log out and back in afterwards: KWin reads the shortcuts at start.
# NO_SESSION=1: files and config keys only (for a throwaway HOME): no downloads, services or live reloads.
# Root steps, separately: pkexec bash akira/bin/sddm-switch.sh (SDDM with the Akira greeter).
set -eu
R=$(dirname "$(readlink -f "$0")")
S=${NO_SESSION:+no}

# plasmashell writes its layout on exit: stop it first, or it overwrites the copied one
[ -n "$S" ] || systemctl --user stop plasma-plasmashell.service
sh "$R/../akira/copy-home.sh" "$R/../akira/home"
sh "$R/../akira/copy-home.sh" "$R/home"

w() { kwriteconfig6 --file "$1" --group "$2" --key "$3" "$4"; }
F='M PLUS 1 Neon,%s,-1,5,%s,0,0,0,0,0,0,0,0,0,0,1'
# shellcheck disable=SC2059
{
    w kdeglobals General font "$(printf "$F" 11 400)"
    w kdeglobals General menuFont "$(printf "$F" 10 400)"
    w kdeglobals General toolBarFont "$(printf "$F" 10 400)"
    w kdeglobals General smallestReadableFont "$(printf "$F" 8 400)"
    w kdeglobals WM activeFont "$(printf "$F" 9 700)"
}
w kdeglobals General fixed 'Moralerspace Neon,10,-1,5,400,0,0,0,0,0,0,0,0,0,0,1'
w kdeglobals General TerminalApplication kitty
w kdeglobals General TerminalService kitty.desktop
w kdeglobals KDE widgetStyle Darkly
w kdeglobals KDE AnimationDurationFactor 0.75
w kdeglobals KDE LookAndFeelPackage org.holman.akira
w kdeglobals Icons Theme Zafiro-Red
w kcminputrc Mouse cursorTheme Simp1e-Tokyo-Night
w plasmarc Theme name Square

# Zafiro-Red: the repo's Zafiro, recolored on top by make-icons.py
if [ ! -d "$HOME/.local/share/icons/Zafiro" ]; then
    mkdir -p "$HOME/.local/share/icons"
    tar -C "$HOME/.local/share/icons" --zstd -xf "$R/../extras/icons/Zafiro.tar.zst"
fi
[ -d "$HOME/.local/share/icons/Zafiro-Red" ] || python3 -I "$R/make-icons.py"

[ -z "$S" ] || exit 0

# Fonts: downloaded, only the families used (the full Moralerspace package is 1 GB); make-fonts.py adds the Neon metrics
F=$HOME/.local/share/fonts/neon-ninja
if [ ! -d "$F" ]; then
    T=$(mktemp -d)
    G=https://raw.githubusercontent.com/google/fonts/main/ofl
    curl -fsSL -o "$T/MPLUS1[wght].ttf" "$G/mplus1/MPLUS1%5Bwght%5D.ttf"
    curl -fsSL -o "$T/DotGothic16-Regular.ttf" "$G/dotgothic16/DotGothic16-Regular.ttf"
    curl -fsSL -o "$T/m.zip" https://github.com/yuru7/moralerspace/releases/download/v2.0.0/Moralerspace_v2.0.0.zip
    echo "56175ee16373ba1a3d2fd5ec46f3b0b6bf0412be7db1481ec7dee757f2e3d557  $T/m.zip" | sha256sum -c --quiet
    bsdtar -xf "$T/m.zip" -C "$T" --strip-components=1 '*/MoralerspaceNeon-*'
    rm "$T/m.zip"
    mkdir -p "$(dirname "$F")"
    mv "$T" "$F"
    chmod 755 "$F"
fi
[ -f "$F/MPLUS1Neon[wght].ttf" ] || python3 -I "$R/make-fonts.py" "$F"
fc-cache "$HOME/.local/share/fonts"

# Services: the Akira bar, and two Plasma helpers nothing here uses (kde/OPTIMIZE.md)
systemctl --user daemon-reload
systemctl --user enable --now quickshell-kde.service
systemctl --user mask --now plasma-kaccess.service plasma-gmenudbusmenuproxy.service

sh "$R/../akira/bin/apply-akira-colors.sh"
plasma-apply-desktoptheme Square
plasma-apply-cursortheme Simp1e-Tokyo-Night
rm -f "$HOME/.cache/plasma_theme_Square.kcache"
qdbus6 org.kde.KWin /KWin reconfigure
systemctl --user start plasma-plasmashell.service
echo "installed. Log out and back in for the shortcuts (Meta, Ctrl+Alt+Del, Meta+X) and the splash."
