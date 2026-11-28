#!/bin/sh
# make-akira-wallpaper.sh [source] [outdir]: builds the dark Akira wallpaper (2560x1440) and its blurred copy (lock screen).
# Run by hand; not installed. Needs ImageMagick (magick).
set -eu
SRC=${1:-$HOME/Pictures/Wallpapers/akira-poster-red-source.png}
OUT=${2:-$HOME/Pictures/Wallpapers}
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
W=2560; H=1440
PW=$((1659 * H / 2212)) # poster width after scaling to height H (1079)
X0=$((W - PW))

# 1. Cover the 4K Ultra HD logo (source box x 40-500, y 2095-2175) with a flat red sampled left of it.
RED=$(magick "$SRC" -format '%[pixel:p{20,2135}]' info:)
magick "$SRC" -fill "$RED" -draw 'rectangle 40,2095 500,2175' -resize "x$H" "$T/poster.png"

# 2. Gradient canvas (left part), poster flush right, darken + saturate + vignette.
# Piecewise gradient built from stacked linear segments (magick has no multi-stop gradient).
seg() { magick -size "${W}x$3" gradient:"$1-$2" "$T/s$4.png"; }
seg '#2a0103' '#7a0b10' $((H * 18 / 100)) 1
seg '#7a0b10' '#c41c22' $((H * 14 / 100)) 2
seg '#c41c22' '#da2228' $((H * 8 / 100)) 3
used=$((H * 18 / 100 + H * 14 / 100 + H * 8 / 100))
magick -size "${W}x$((H - used))" xc:'#da2228' "$T/s4.png"
magick "$T/s1.png" "$T/s2.png" "$T/s3.png" "$T/s4.png" -append "$T/grad.png"

# Vignette centred at 75% x, 55% y: oversized radial gradient cropped so its centre lands there.
magick -size "$((W * 2))x$((H * 2))" radial-gradient:white-gray45 -crop "${W}x${H}+$((W / 4))+$((H * 45 / 100))" +repage "$T/vig.png"
magick "$T/grad.png" "$T/poster.png" -geometry "+$X0+0" -composite \
    -fill black -colorize 58% -modulate 100,115,100 "$T/vig.png" -compose multiply -composite "$OUT/akira-poster-dark.png"
magick "$OUT/akira-poster-dark.png" -blur 0x18 "$OUT/akira-poster-dark-blur.png"
echo "wrote $OUT/akira-poster-dark.png and $OUT/akira-poster-dark-blur.png"
