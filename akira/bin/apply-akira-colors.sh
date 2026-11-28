#!/bin/sh
# apply-akira-colors.sh: select the Akira KDE color scheme, regenerate the GTK 3/4 colors.css
# from it (same @define-color names as Breeze's generator, so nothing depends on the previous
# file), and set the Mousepad scheme. Safe to repeat. Run `sh akira/install.sh` (or the kde/hypr installer) first.
set -eu
# AKIRA_SCHEME overrides the scheme file (test only: skips the plasma and gsettings steps)
S="${AKIRA_SCHEME:-$HOME/.local/share/color-schemes/Akira.colors}"

# c GROUP KEY -> #rrggbb from the scheme file
# Fails (the caller's plain assignment then aborts the script) when the key is missing or malformed.
c() {
    v=$(kreadconfig6 --file "$S" --group "$1" --key "$2")
    case $v in [0-9]*,[0-9]*,[0-9]*) ;; *) echo "missing or bad $1/$2 in $S" >&2; return 1 ;; esac
    echo "$v" | awk -F, '{printf "#%02x%02x%02x", $1, $2, $3}'
}
# m FG BG PCT -> FG over BG at PCT percent
m() { awk -v a="$1" -v b="$2" -v p="$3" 'function h(s,i){return strtonum("0x" substr(s,i,2))}
  BEGIN{printf "#"; for(i=2;i<=6;i+=2) printf "%02x", (h(a,i)*p+h(b,i)*(100-p))/100+0.5}'; }

BG=$(c Colors:Window BackgroundNormal);   FG=$(c Colors:Window ForegroundNormal)
VBG=$(c Colors:View BackgroundNormal)
BTN=$(c Colors:Button BackgroundNormal);  BFG=$(c Colors:Button ForegroundNormal)
DF=$(c Colors:Button DecorationFocus);    DH=$(c Colors:Button DecorationHover)
VDF=$(c Colors:View DecorationFocus);     VDH=$(c Colors:View DecorationHover)
SEL=$(c Colors:Selection BackgroundNormal); SELFG=$(c Colors:Selection ForegroundNormal)
SELH=$(c Colors:Selection DecorationHover)
HBG=$(c Colors:Header BackgroundNormal);  HFG=$(c Colors:Header ForegroundNormal)
TBG=$(c Colors:Tooltip BackgroundNormal); TFG=$(c Colors:Tooltip ForegroundNormal)
LINK=$(c Colors:Window ForegroundLink);   VIS=$(c Colors:Window ForegroundVisited)
NEG=$(c Colors:Window ForegroundNegative); NEU=$(c Colors:Window ForegroundNeutral); POS=$(c Colors:Window ForegroundPositive)
# derived (Breeze blends the same way; percentages are ours)
BORD=$(m "$FG" "$BG" 20);  IBORD=$(m "$FG" "$BG" 10)
IFG=$(m "$FG" "$BG" 30);   IBG=$(m "$FG" "$BG" 8)
IBASE=$(m "$FG" "$VBG" 6); IBASEFG=$(m "$FG" "$VBG" 25)
IBTN=$(m "$FG" "$BTN" 10); IBFG=$(m "$FG" "$BG" 35)
IDF=$(m "$DF" "$BG" 30);   IDH=$(m "$DH" "$BG" 30)
UNSEL=$(m "$SEL" "$BG" 33); TBORD=$(m "$TFG" "$TBG" 25)
INEG=$(m "$NEG" "$BG" 25); IPOS=$(m "$POS" "$BG" 25); INEU=$(m "$NEU" "$BG" 25)

gen() {
while read -r n v; do eval "printf '@define-color %s %s;\n' \"$n\" \"\$$v\""; done <<'T'
borders_breeze BORD
content_view_bg_breeze VBG
error_color_backdrop_breeze NEG
error_color_breeze NEG
error_color_insensitive_backdrop_breeze INEG
error_color_insensitive_breeze INEG
insensitive_base_color_breeze IBASE
insensitive_base_fg_color_breeze IBASEFG
insensitive_bg_color_breeze IBG
insensitive_borders_breeze IBORD
insensitive_fg_color_breeze IFG
insensitive_selected_bg_color_breeze IBG
insensitive_selected_fg_color_breeze IFG
insensitive_unfocused_bg_color_breeze IBG
insensitive_unfocused_fg_color_breeze IFG
insensitive_unfocused_selected_bg_color_breeze IBG
insensitive_unfocused_selected_fg_color_breeze IFG
link_color_breeze LINK
link_visited_color_breeze VIS
success_color_backdrop_breeze POS
success_color_breeze POS
success_color_insensitive_backdrop_breeze IPOS
success_color_insensitive_breeze IPOS
theme_base_color_breeze VBG
theme_bg_color_breeze BG
theme_button_background_backdrop_breeze BTN
theme_button_background_backdrop_insensitive_breeze IBTN
theme_button_background_insensitive_breeze IBTN
theme_button_background_normal_breeze BTN
theme_button_decoration_focus_backdrop_breeze DF
theme_button_decoration_focus_backdrop_insensitive_breeze IDF
theme_button_decoration_focus_breeze DF
theme_button_decoration_focus_insensitive_breeze IDF
theme_button_decoration_hover_backdrop_breeze DH
theme_button_decoration_hover_backdrop_insensitive_breeze IDH
theme_button_decoration_hover_breeze DH
theme_button_decoration_hover_insensitive_breeze IDH
theme_button_foreground_active_backdrop_breeze BFG
theme_button_foreground_active_backdrop_insensitive_breeze IFG
theme_button_foreground_active_breeze SELFG
theme_button_foreground_active_insensitive_breeze IFG
theme_button_foreground_backdrop_breeze BFG
theme_button_foreground_backdrop_insensitive_breeze IBFG
theme_button_foreground_insensitive_breeze IBFG
theme_button_foreground_normal_breeze BFG
theme_fg_color_breeze FG
theme_header_background_backdrop_breeze HBG
theme_header_background_breeze HBG
theme_header_background_light_breeze HBG
theme_header_foreground_backdrop_breeze HFG
theme_header_foreground_breeze HFG
theme_header_foreground_insensitive_backdrop_breeze HFG
theme_header_foreground_insensitive_breeze HFG
theme_hovering_selected_bg_color_breeze SELH
theme_selected_bg_color_breeze SEL
theme_selected_fg_color_breeze SELFG
theme_text_color_breeze FG
theme_titlebar_background_backdrop_breeze HBG
theme_titlebar_background_breeze HBG
theme_titlebar_background_light_breeze HBG
theme_titlebar_foreground_backdrop_breeze HFG
theme_titlebar_foreground_breeze HFG
theme_titlebar_foreground_insensitive_backdrop_breeze HFG
theme_titlebar_foreground_insensitive_breeze HFG
theme_unfocused_base_color_breeze VBG
theme_unfocused_bg_color_breeze BG
theme_unfocused_fg_color_breeze FG
theme_unfocused_selected_bg_color_alt_breeze UNSEL
theme_unfocused_selected_bg_color_breeze UNSEL
theme_unfocused_selected_fg_color_breeze FG
theme_unfocused_text_color_breeze FG
theme_unfocused_view_bg_color_breeze IBASE
theme_unfocused_view_text_color_breeze IBASEFG
theme_view_active_decoration_color_breeze VDF
theme_view_hover_decoration_color_breeze VDH
tooltip_background_breeze TBG
tooltip_border_breeze TBORD
tooltip_text_breeze TFG
unfocused_borders_breeze BORD
unfocused_insensitive_borders_breeze IBORD
warning_color_backdrop_breeze NEU
warning_color_breeze NEU
warning_color_insensitive_backdrop_breeze INEU
warning_color_insensitive_breeze INEU
T
}
TMP=$(mktemp)
trap 'rm -f "$TMP" "$HOME"/.config/gtk-[34].0/colors.css.new' EXIT
gen > "$TMP"
for g in 3 4; do
    cp "$TMP" "$HOME/.config/gtk-$g.0/colors.css.new"
    mv "$HOME/.config/gtk-$g.0/colors.css.new" "$HOME/.config/gtk-$g.0/colors.css"
done
[ -n "${AKIRA_SCHEME:-}" ] && exit 0
plasma-apply-colorscheme Akira
gsettings set org.xfce.mousepad.preferences.view color-scheme akira
