#!/usr/bin/env python3
"""Writes the Zafiro-Red icon theme (and its Zafiro-Red-Lines fallback) to ~/.local/share/icons.
Split from neon-ninja/build-theme.py: Akira on Plasma keeps Neon Ninja's icons.

  make-icons.py                  Zafiro-Red, on top of ~/.local/share/icons/Zafiro (kde/install.sh unpacks it first)
  make-icons.py zafiro-extra D   icons/zafiro-extra.tar.zst, from D: the Dark folder of zayronxio/Zafiro-icons
"""
import colorsys, os, re, shutil, subprocess, sys

HOME = os.path.expanduser('~')
REPO = os.path.dirname(os.path.realpath(__file__))
ICONS = 'Zafiro-Red'
APP_ICONS = {
    'com.rtosta.zapzap': 'whatsapp',
    'appimagekit_0761d8deb669414dd30de877918d42d5_todoist': 'todoist',
    'net.lutris.Lutris': 'lutris',
    'org.gnome.Meld': 'meld',
    'java27-openjdk': 'java',
    'btop': 'utilities-system-monitor',  # the icon Zafiro gives htop
    'haruna': 'com.georgefb.haruna.desktop',
    'org.prismlauncher.PrismLauncher': 'minecraft',
    'gh-desktop-plus': 'github-desktop',  # Desktop Plus is a GitHub Desktop fork
    'com.heroicgameslauncher.hgl': 'epic-games',
}
# Directories of the upstream Zafiro that add to the repo's copy, as upstream defines them. Not its panel: the tray stays Papirus.
ZAFIRO_EXTRA = {
    'apps/scalable': 'Context=Applications\nSize=48\nMinSize=16\nMaxSize=512\nType=Scalable',
    'mimetypes/48': 'Context=MimeTypes\nSize=48\nMinSize=8\nMaxSize=512\nType=Scalable',
    'devices/48': 'Context=Devices\nSize=48\nMinSize=8\nMaxSize=1024\nType=Scalable',
    'devices/22': 'Context=Devices\nSize=22\nType=Scalable',
    'categories/22-Dark': 'Context=Categories\nSize=22\nMinSize=8\nMaxSize=256\nType=Scalable',
    'emblems/16': 'Context=Emblems\nSize=16\nMinSize=8\nMaxSize=512\nType=Scalable',
    'places/16-A': 'Context=Places\nSize=16\nMinSize=8\nMaxSize=32\nType=Scalable',
    'actions/16-Dark': 'Context=Actions\nSize=16\nType=Fixed',
    'actions/22-Dark': 'Context=Actions\nSize=22\nType=Fixed',
}
# Breeze's one-color directories: what no Zafiro has, without the colored icons that clash with it.
# Except applets from 48 up and emotes, which are colored but only show in the widget list and among faces.
BREEZE_LINES = {'actions': (12, 16, 22, 24, 32), 'status': (16, 22, 24), 'applets': (16, 22, 48, 256), 'devices': (16, 22),
                'emblems': (8, 16, 22), 'animations': (16, 22), 'categories': (22,), 'preferences': (22,), 'emotes': (22,)}


def zafiro_extra(upstream):
    have = set()
    for _, _, files in os.walk(f'{HOME}/.local/share/icons/Zafiro', followlinks=True):
        have |= {f.rsplit('.', 1)[0] for f in files}
    # KDE shortens a missing name at its dashes within each theme before trying the next, and Zafiro-Red comes first:
    # an `edit` in it would replace Zafiro's edit-find
    prefixes = {h[:i] for h in have for i, c in enumerate(h) if c == '-'}
    new = sorted(f'{d}/{f}' for d in ZAFIRO_EXTRA for f in os.listdir(f'{upstream}/{d}')
                 if f.rsplit('.', 1)[0] not in have and os.path.exists(f'{upstream}/{d}/{f}')
                 and re.sub(r'(-x-generic|-symbolic)$', '', f.rsplit('.', 1)[0]) not in prefixes)
    os.makedirs(f'{REPO}/icons', exist_ok=True)
    subprocess.run(['tar', '-C', upstream, '-h', '--sort=name', '--owner=0', '--group=0', '--mtime=@0', '--zstd',
                    '-cf', f'{REPO}/icons/zafiro-extra.tar.zst', '-T', '-'], input='\n'.join(new), text=True, check=True)


def zafiro_red():
    # Zafiro with every folder in the accent's hue, Papirus' monochrome tray and the upstream icons the repo's copy lacks.
    # What is not here falls back to Zafiro, and what Zafiro lacks (half of the names Plasma asks for, which would otherwise
    # be blank) to a theme with Breeze's one-color icons. Mime types then fall back to Zafiro's generic ones.
    source = f'{HOME}/.local/share/icons/Zafiro/places/48'
    root = f'{HOME}/.local/share/icons/{ICONS}'
    shutil.rmtree(root, ignore_errors=True)
    os.makedirs(f'{root}/places/48')
    os.makedirs(f'{root}/panel')

    def red(match):
        code = match.group(0)
        hue, light, saturation = colorsys.rgb_to_hls(*(int(code[i:i + 2], 16) / 255 for i in (1, 3, 5)))
        if saturation < 0.08 and not 0.6 < light < 0.9:  # white glyphs and black shadows stay; the plain folder's gray does not
            return code
        return '#%02x%02x%02x' % tuple(round(c * 255) for c in colorsys.hls_to_rgb(351 / 360, max(0.34, min(light, 0.66)), 0.72))

    recolored = {n for n in os.listdir(source) if re.match(r'(folder|user-(home|desktop|bookmarks))', n)
                 and n.endswith('.svg') and not os.path.islink(f'{source}/{n}')}
    for name in os.listdir(source):
        target = os.path.basename(os.path.realpath(f'{source}/{name}'))
        if name in recolored:
            with open(f'{source}/{name}') as f, open(f'{root}/places/48/{name}', 'w') as o:
                o.write(re.sub(r'#[0-9a-fA-F]{6}\b', red, f.read()))
        elif target in recolored:
            os.symlink(target, f'{root}/places/48/{name}')
    sizes = (16, 22, 24)
    for size in sizes:
        os.symlink(f'/usr/share/icons/Papirus-Dark/{size}x{size}/panel', f'{root}/panel/{size}')
    # Papirus has no clipboard icon under the name Plasma asks for, so it would get Zafiro's in color
    os.makedirs(f'{root}/status/22')
    os.symlink('/usr/share/icons/breeze-dark/status/22/klipper-symbolic.svg', f'{root}/status/22/klipper-symbolic.svg')
    subprocess.run(['tar', '-C', root, '--zstd', '-xf', f'{REPO}/icons/zafiro-extra.tar.zst'], check=True)
    # Files of no known type, in Zafiro itself: in Zafiro-Red, by the rule above, it would replace every application-* icon.
    # Without it they get Adwaita's 16 px image, blurred.
    for name in ('application-x-generic', 'unknown'):
        shutil.copy(f'{REPO}/icons/application-x-generic.svg', f'{HOME}/.local/share/icons/Zafiro/mimetypes/48/{name}.svg')
    # Office documents: Zafiro's muted fills read as gray on a dark background, so each takes its program's color
    office = {'#94add1': '#2b7cd3', '#7378b1': '#2b7cd3', '#a7ac93': '#21a366', '#ce8e64': '#d35230',
              '#659b92': '#a4373a'}
    for d in (f'{HOME}/.local/share/icons/Zafiro/mimetypes/48', f'{root}/mimetypes/48'):
        for name in os.listdir(d):
            if name.endswith('.svg') and not os.path.islink(f'{d}/{name}'):
                with open(f'{d}/{name}', errors='replace') as f:
                    svg = f.read()
                new = re.sub(r'#[0-9a-fA-F]{6}\b', lambda m: office.get(m.group(0).lower(), m.group(0)), svg)
                if new != svg:
                    with open(f'{d}/{name}', 'w') as o:
                        o.write(new)
    # Draw shares its drawing with SVG images, which keep their color: it gets its own copy, here in the first theme
    odf = 'application-vnd.oasis.opendocument'
    with open(f'{HOME}/.local/share/icons/Zafiro/mimetypes/48/{odf}.graphics.svg') as f, open(f'{root}/mimetypes/48/{odf}.graphics.svg', 'w') as o:
        o.write(f.read().replace('#6f918a', '#e8a33d'))
    os.symlink(f'{odf}.database.svg', f'{root}/mimetypes/48/{odf}.base.svg')
    # Apps Zafiro has an icon for under another name. Copies, since the source may be in either theme.
    # ponytail: exact names, so Java's version and the AppImage's hash need updating if they change
    for name, source in APP_ICONS.items():
        found = f'{root}/apps/scalable/{source}.svg'
        if not os.path.exists(found):
            found = f'{HOME}/.local/share/icons/Zafiro/apps/scalable/{source}.svg'
        shutil.copy(found, f'{root}/apps/scalable/{name}.svg')
    lines = f'{root}-Lines'
    shutil.rmtree(lines, ignore_errors=True)
    breeze = [f'{c}/{s}' for c, group in BREEZE_LINES.items() for s in group]
    for d in breeze:
        os.makedirs(os.path.dirname(f'{lines}/{d}'), exist_ok=True)
        os.symlink(f'/usr/share/icons/breeze-dark/{d}', f'{lines}/{d}')
    with open(f'{lines}/index.theme', 'w') as f:
        f.write(f'[Icon Theme]\nName={ICONS}-Lines\nComment=Breeze one-color icons, the last fallback of {ICONS}\nHidden=true\n'
                'Directories=' + ','.join(breeze) + '\n\n'
                + '\n'.join(f'[{d}]\nSize={d.split("/")[1]}\nType=Fixed\n' for d in breeze))
    with open(f'{root}/index.theme', 'w') as f:
        # The panel comes before the additions, so that a name in both stays monochrome in the tray
        f.write(f'[Icon Theme]\nName={ICONS}\nComment=Zafiro with red folders\nInherits=Zafiro,{ICONS}-Lines\n'
                'Directories=places/48,status/22,' + ','.join([f'panel/{s}' for s in sizes] + list(ZAFIRO_EXTRA)) + '\n\n'
                + ''.join(f'[{d}]\n{spec}\n\n' for d, spec in ZAFIRO_EXTRA.items()) +
                '[status/22]\nContext=Status\nSize=22\nType=Fixed\n\n'
                # From 32 px up: the Zafiro below keeps its own smaller line icons for the places panel
                '[places/48]\nContext=Places\nSize=48\nMinSize=32\nMaxSize=512\nType=Scalable\n\n'
                + '\n'.join(f'[panel/{s}]\nContext=Status\nSize={s}\nType=Fixed\n' for s in sizes))


if __name__ == '__main__':
    if sys.argv[1:2] == ['zafiro-extra'] and len(sys.argv) == 3:
        zafiro_extra(sys.argv[2])
    elif not sys.argv[1:]:
        zafiro_red()
    else:
        sys.exit(__doc__)
