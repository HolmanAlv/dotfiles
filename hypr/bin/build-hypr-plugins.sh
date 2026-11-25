#!/bin/sh
# build-hypr-plugins.sh: builds hyprbars from hyprland-plugins at the newest tag matching the running Hyprland
# major.minor and installs it to ~/.local/lib/hypr-plugins/. Run after every Hyprland update, then `hyprctl reload`.
# Also builds hypr-dynamic-cursors (shake to find) at the pinned commit DC_REV below. Never touches the live session. URL can be overridden with HYPR_PLUGINS_URL (local mirror).
set -eu
URL=${HYPR_PLUGINS_URL:-https://github.com/hyprwm/hyprland-plugins}
SRC=$HOME/.cache/hypr-plugins-src
OUT=$HOME/.local/lib/hypr-plugins
tag=$(hyprctl version -j | jq -r .tag)  # v0.57.2
mm=$(printf '%s' "$tag" | cut -d. -f1,2)  # v0.57
mkdir -p "$OUT"
rc=0

# Each plugin builds in its own subshell: a failure (offline fetch, bad checkout, build error) removes that plugin's
# stale .so (one built for an older Hyprland must not be loaded), is reported, and the next plugin still builds. Exit stays non-zero.
# (`set -e` is ignored inside a function called with `||`, so the steps are chained with && instead.)
build_hyprbars() (
    { if [ -d "$SRC/.git" ]; then git -C "$SRC" fetch --tags --quiet; else git clone --quiet "$URL" "$SRC"; fi; } &&
    want=$(git -C "$SRC" tag -l "$mm.*" | sort -V | tail -1) &&
    { [ -n "$want" ] || { echo "no hyprland-plugins tag matching $mm.*" >&2; false; }; } &&
    git -C "$SRC" checkout --quiet "$want" &&
    { make -C "$SRC/hyprbars" clean >/dev/null 2>&1 || true; } &&
    make -C "$SRC/hyprbars" &&
    install -m 755 "$SRC/hyprbars/hyprbars.so" "$OUT/hyprbars.so" &&
    echo "built hyprbars from hyprland-plugins $want for Hyprland $tag -> $OUT/hyprbars.so"
)

# hypr-dynamic-cursors: no tag and no hyprpm commit pin exists for Hyprland 0.57 (last pin: v0.56.2). Pinned to main commit
# 2a8d0b7 (2026-10-05, "use new render contexts"): it compiles against 0.57.2 headers and passed a nested load test.
# Bump DC_REV after a Hyprland update (check hyprpm.toml in the repo), never follow a branch head.
DC_REV=2a8d0b735328d874a78ca93b2f201649f712a74a
DC_SRC=$HOME/.cache/hypr-dyncursors-src
DC_URL=${HYPR_DYNCURSORS_URL:-https://github.com/VirtCode/hypr-dynamic-cursors}
build_dyncursors() (
    { if [ -d "$DC_SRC/.git" ]; then git -C "$DC_SRC" fetch --quiet origin; else git clone --quiet "$DC_URL" "$DC_SRC"; fi; } &&
    git -C "$DC_SRC" checkout --quiet "$DC_REV" &&
    { make -C "$DC_SRC" clean >/dev/null 2>&1 || true; } &&
    make -C "$DC_SRC" all &&
    install -m 755 "$DC_SRC/out/dynamic-cursors.so" "$OUT/dynamic-cursors.so" &&
    echo "built dynamic-cursors $DC_REV for Hyprland $tag -> $OUT/dynamic-cursors.so"
)
build_hyprbars || { rm -f "$OUT/hyprbars.so"; echo "hyprbars failed for Hyprland $tag; no title bars" >&2; rc=1; }
build_dyncursors || { rm -f "$OUT/dynamic-cursors.so"; echo "dynamic-cursors failed for Hyprland $tag; no shake cursor" >&2; rc=1; }
exit $rc
