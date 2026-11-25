#!/bin/sh
# build-hypr-plugins.sh: builds hyprbars from hyprland-plugins at the newest tag matching the running Hyprland
# major.minor and installs it to ~/.local/lib/hypr-plugins/. Run after every Hyprland update, then `hyprctl reload`.
# Never touches the live session. URL can be overridden with HYPR_PLUGINS_URL (local mirror).
set -eu
URL=${HYPR_PLUGINS_URL:-https://github.com/hyprwm/hyprland-plugins}
SRC=$HOME/.cache/hypr-plugins-src
OUT=$HOME/.local/lib/hypr-plugins
tag=$(hyprctl version -j | jq -r .tag)  # v0.57.2
mm=$(printf '%s' "$tag" | cut -d. -f1,2)  # v0.57
if [ -d "$SRC/.git" ]; then git -C "$SRC" fetch --tags --quiet; else git clone --quiet "$URL" "$SRC"; fi
want=$(git -C "$SRC" tag -l "$mm.*" | sort -V | tail -1)
[ -n "$want" ] || { echo "no hyprland-plugins tag matching $mm.*" >&2; exit 1; }
git -C "$SRC" checkout --quiet "$want"
make -C "$SRC/hyprbars" clean >/dev/null 2>&1 || true
make -C "$SRC/hyprbars"
mkdir -p "$OUT"
install -m 755 "$SRC/hyprbars/hyprbars.so" "$OUT/hyprbars.so"
echo "built hyprbars from hyprland-plugins $want for Hyprland $tag -> $OUT/hyprbars.so"
