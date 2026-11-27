#!/usr/bin/env python3
"""Writes the Aurorae window decoration "Akira" to kde/home: title bar in the window color with the top-right corner
chamfered (as the bar's popups), a 2 px red top line on the active window, and line-drawn buttons that turn red on hover.

Only filled shapes inside each element: a stroke past an element's box makes KSvg rescale it (see make-square-theme.py).
Run it again after changing this file; the result is what install.sh copies.
"""
import pathlib
import shutil

OUT = pathlib.Path(__file__).resolve().parent / 'home/.local/share/aurorae/themes/Akira'

BAR = '#0d0f15'        # Akira window background
SEP = '#1c1f2a'        # line under the title bar
RED = '#e0262b'
FG, DIM, OFF = '#d9dce4', '#6b7080', '#3a3f50'
DARK = '#0b0c11'

TITLE_H = 26           # title bar height = TitleEdgeTop + TitleHeight + TitleEdgeBottom
CUT = 12               # chamfer
BW, BH = 30, 26        # button box


def poly(points, color, opacity=1):
    return f'<polygon points="{points}" fill="{color}" fill-opacity="{opacity}"/>'


def rect(x, y, w, h, color, opacity=1):
    return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{color}" fill-opacity="{opacity}"/>'


def decoration():
    """Nine tiles per state. Borders are 0, so only the top row shows; the rest sits under the window."""
    out, y0 = [], 0
    for state, accent, accent_h in (('', RED, 2), ('inactive-', OFF, 1)):
        p = f'decoration-{state}'
        t, y = CUT, y0
        x = [0, t + 2, 2 * (t + 2)]
        # top row: bar fill, accent line on top, separator at the bottom
        for name, xx in (('topleft', x[0]), ('top', x[1])):
            out.append(f'<g id="{p}{name}">{rect(xx, y, t, TITLE_H, BAR)}{rect(xx, y, t, accent_h, accent)}'
                       f'{rect(xx, y + TITLE_H - 1, t, 1, SEP)}</g>')
        xx = x[2]
        d = round(accent_h * 1.42, 2)
        kept = f'{xx},{y} {xx + t},{y + t} {xx + t},{y + TITLE_H} {xx},{y + TITLE_H}'
        band = f'{xx},{y} {xx + t},{y + t} {xx + t},{y + t + d} {xx},{y + d}'
        out.append(f'<g id="{p}topright">{poly(kept, BAR)}{poly(band, accent)}{rect(xx, y + TITLE_H - 1, t, 1, SEP)}</g>')
        # middle and bottom rows: plain fill (hidden under the client with zero borders)
        for row, names in ((1, ('left', 'center', 'right')), (2, ('bottomleft', 'bottom', 'bottomright'))):
            yy = y + TITLE_H + 2 + (row - 1) * (t + 2)
            for name, xx in zip(names, x):
                out.append(f'<g id="{p}{name}">{rect(xx, yy, t, t, BAR)}</g>')
        y0 = y + TITLE_H + 2 + 2 * (t + 2) + 4
    # Maximized: Aurorae draws only the center, stretched over the title bar height; no chamfer at the screen edge.
    for state, accent, accent_h in (('maximized-', RED, 2), ('maximized-inactive-', OFF, 1)):
        p, y = f'decoration-{state}', y0
        for n, name in enumerate(('topleft', 'top', 'topright', 'left', 'center', 'right', 'bottomleft', 'bottom', 'bottomright')):
            xx = n * 14
            g = rect(xx, y, 12, TITLE_H, BAR)
            if name == 'center':
                g += rect(xx, y, 12, accent_h, accent) + rect(xx, y + TITLE_H - 1, 12, 1, SEP)
            out.append(f'<g id="{p}{name}">{g}</g>')
        y0 = y + TITLE_H + 4
    return f'<svg xmlns="http://www.w3.org/2000/svg" width="{9 * 14}" height="{y0}">' + ''.join(out) + '</svg>\n'


# Button glyphs, 10x10, centered in the box; shapes built from rects/polygons only.
GX, GY = (BW - 10) // 2, (BH - 10) // 2


def glyph(kind, color):
    x, y = GX, GY
    if kind == 'minimize':
        return rect(x, y + 8, 10, 1.5, color)
    if kind == 'maximize':      # square outline, top-right corner cut
        return (rect(x, y, 7, 1.5, color) + poly(f'{x + 7},{y} {x + 10},{y + 3} {x + 10},{y + 5} {x + 7},{y + 1.5}', color)
                + rect(x + 8.5, y + 3, 1.5, 7, color) + rect(x, y + 8.5, 10, 1.5, color) + rect(x, y, 1.5, 10, color))
    if kind == 'restore':       # back square (top-right) and front square (bottom-left)
        back = rect(x + 3, y, 7, 1.5, color) + rect(x + 8.5, y, 1.5, 7, color)
        fx, fy = x, y + 3
        front = (rect(fx, fy, 7, 1.5, color) + rect(fx, fy + 5.5, 7, 1.5, color)
                 + rect(fx, fy, 1.5, 7, color) + rect(fx + 5.5, fy, 1.5, 7, color))
        return back + front
    if kind == 'close':         # X from two bands
        w = 1.1
        return (poly(f'{x},{y + w} {x + w},{y} {x + 10},{y + 10 - w} {x + 10 - w},{y + 10}', color)
                + poly(f'{x + 10 - w},{y} {x + 10},{y + w} {x + w},{y + 10} {x},{y + 10 - w}', color))
    raise ValueError(kind)


def button(kind):
    hot = DARK if kind == 'close' else RED
    states = {
        'active': (None, 0, FG),
        'hover': (RED, 1 if kind == 'close' else 0.18, hot),
        'pressed': (RED, 0.8 if kind == 'close' else 0.35, hot),
        'inactive': (None, 0, DIM),
        'hover-inactive': (RED, 1 if kind == 'close' else 0.18, hot),
        'pressed-inactive': (RED, 0.8 if kind == 'close' else 0.35, hot),
        'deactivated': (None, 0, OFF),
    }
    out = []
    for n, (state, (bg, op, color)) in enumerate(states.items()):
        # each state in its own box; a full-size (maybe transparent) rect fixes the element bounds
        ox = n * (BW + 2)
        g = rect(0, 0, BW, BH, bg or BAR, op) + glyph(kind, color)
        out.append(f'<g id="{state}-center" transform="translate({ox},0)">{g}</g>')
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{len(states) * (BW + 2)}" height="{BH}">'
            + ''.join(out) + '</svg>\n')


RC = f"""[General]
ActiveTextColor=217,220,228
InactiveTextColor=107,112,128
Animation=150
LeftButtons=
RightButtons=IAX
Shadow=false
TitleAlignment=Center
TitleVerticalAlignment=Center
UseTextShadow=false

[Layout]
BorderBottom=0
BorderLeft=0
BorderRight=0
ButtonHeight={BH}
ButtonMarginTop=0
ButtonSpacing=0
ButtonWidth={BW}
ExplicitButtonSpacer=8
PaddingBottom=0
PaddingLeft=0
PaddingRight=0
PaddingTop=0
TitleBorderLeft=8
TitleBorderRight=8
TitleEdgeBottom=0
TitleEdgeBottomMaximized=0
TitleEdgeLeft=8
TitleEdgeLeftMaximized=8
TitleEdgeRight={CUT}
TitleEdgeRightMaximized=0
TitleEdgeTop=0
TitleEdgeTopMaximized=0
TitleHeight={TITLE_H}
"""

META = """[Desktop Entry]
Name=Akira
Comment=Akira title bar: chamfered top-right corner, red accent, line buttons
X-KDE-PluginInfo-Author=Holman Alvarado
X-KDE-PluginInfo-Name=Akira
X-KDE-PluginInfo-Version=1
X-KDE-PluginInfo-License=MIT
X-KDE-PluginInfo-EnabledByDefault=true
"""

if __name__ == '__main__':
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    (OUT / 'decoration.svg').write_text(decoration())
    for kind in ('minimize', 'maximize', 'restore', 'close'):
        (OUT / f'{kind}.svg').write_text(button(kind))
    (OUT / 'Akirarc').write_text(RC)
    (OUT / 'metadata.desktop').write_text(META)
