# Plasma (Akira) optimization log

Measured with `~/.local/bin/desktop-mem <label>` on a fresh login with only kitty open (PSS, MB).
KWin is root-only (CAP_SYS_NICE makes it non-dumpable): read with `pkexec` from `/proc/<pid>/smaps_rollup`.

## Baselines

| Session | Desktop-specific | KWin | Note |
|---|---|---|---|
| Hyprland (2026-11-24) | 437 | included | Hyprland itself is counted |
| Plasma, Neon Ninja (2026-11-24) | 567 | not counted | |
| Plasma Akira, before (2026-11-28) | 486 | 233 | 719 with KWin |
| Plasma Akira, after (2026-11-28) | 423 | 216 | 639 with KWin: -80 MB |

The changes themselves account for ~20 MB (kaccess 11, gmenudbusmenuproxy 4, kded6 28 → 23). The rest is run-to-run variance
(qs 111 → 85, plasmashell 197 → 181, KWin 233 → 216 with nothing changed in them), so expect ±30 MB between logins.

## Fixes before measuring (2026-11-28)

- `desktop-mem` excluded ZapZap but not its `QtWebEngineProc` helpers (~1 GB); now excluded, and root-only processes are listed.
- Sunshine (main, tablet, third): drop-in `PartOf=graphical-session.target`. On logout Sunshine failed and `Restart=on-failure`
  relaunched it with no Wayland display, so it ran without video until restarted. Undo: delete
  `~/.config/systemd/user/<unit>.d/session.conf`, `systemctl --user daemon-reload`.

## Decoration: Aurorae "Akira" vs Darkly (2026-11-28)

KWin PSS with 10 extra windows: Aurorae 229, Darkly 230 (233 with none). No measurable per-window cost. Switching decorations
in a running session left +21 MB in KWin until the next login. Kept Aurorae.

## Changes

| What | Why | Undo | Saves |
|---|---|---|---|
| `systemctl --user mask --now plasma-kaccess.service` | accessibility daemon (sticky keys, screen reader toggle), unused | `systemctl --user unmask plasma-kaccess.service` | ~11 |
| `systemctl --user mask --now plasma-gmenudbusmenuproxy.service` | exports GTK menus to a global menu; no global menu here | `systemctl --user unmask plasma-gmenudbusmenuproxy.service` | ~4 |
| kded modules off (`setModuleAutoloading <m> false`, stored in `~/.config/kded5rc`): donationmessage, kded_bolt, wpad_detector, smbwatcher, baloosearchmodule, appmenu, kded_accounts, kameleon, lookandfeelautoswitcher | unused (no Thunderbolt, proxy, Samba, Baloo, global menu, online accounts, RGB keyboard); lookandfeelautoswitcher could re-apply a global theme over Akira | `qdbus6 org.kde.kded6 /kded org.kde.kded6.setModuleAutoloading <m> true` | part of kded6 (28) |

## Kept on purpose

KWallet/ksecretd (browser keys, SSH passphrases via ksshaskpass, portal secrets), avahi (Sunshine discovery),
ananicy-cpp and dmemcg-booster (gaming), appimagelauncherd (AppImages in use), xembedsniproxy (X11/Wine tray icons),
Baloo already off, KRunner D-Bus activated only, tearing already allowed by default.
