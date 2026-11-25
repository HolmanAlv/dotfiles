-- autostart.lua: session helpers, started once per Hyprland session.
-- XDG autostart entries (arch-update-tray, blueman, gnome-keyring, pam_kwallet_init...) are started by uwsm itself,
-- and the Sunshine units and Quickshell (quickshell.service, bar + dock + tray) come with graphical-session.target.

hl.on("hyprland.start", function()
    local function app(cmd) hl.exec_cmd("uwsm app -- " .. cmd) end
    app("/usr/lib/hyprpolkitagent/hyprpolkitagent")
    app("hypridle")
    app("hyprpaper") -- kept: a Quickshell wallpaper cost more (software render needs ~45 MB of shm buffers)
    app("hyprsunset")
    app("mako")
    app("wl-paste --type text --watch cliphist store")
    app("wl-paste --type image --watch cliphist store")
    app("nm-applet --indicator")
    hl.exec_cmd("kbuildsycoca6") -- KDE app menus ("Open with") with XDG_MENU_PREFIX=arch-
end)
