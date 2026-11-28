#!/bin/sh
# Checks fonts and the generated wallpapers. Exit 0 = all good.
W=$HOME/Pictures/Wallpapers
fail=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
fc-list | grep -q "Chakra Petch" && ok chakra || bad chakra
[ "$(fc-match 'sans-serif:lang=ja' family)" = "Noto Sans CJK JP" ] && ok cjk-ja || bad cjk-ja
for f in akira-poster-dark akira-poster-dark-blur; do
    [ "$(magick identify -format %wx%h "$W/$f.png" 2>/dev/null)" = 2560x1440 ] && ok "$f size" || bad "$f size"
done
# Old logo box (dest coords): 300x52 at +1506+1364; reference patch 150 px above.
m() { magick "$W/akira-poster-dark.png" -crop "300x52+1506+$1" +repage -colorspace Gray -format '%[fx:mean*100]' info: 2>/dev/null; }
a=$(m 1364); b=$(m 1214)
if [ -n "$a" ] && [ -n "$b" ] && awk "BEGIN{d=$a-$b; if(d<0)d=-d; exit !(d<8)}"; then ok "logo gone ($a vs $b)"; else bad "logo gone ($a vs $b)"; fi
exit $fail
