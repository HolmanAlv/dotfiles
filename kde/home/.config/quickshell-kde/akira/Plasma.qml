pragma Singleton
import Quickshell
import QtQuick

// KDE applet popups. The applets live in the Plasma top panel hidden under the bar; each has a global
// shortcut "activate widget <id>" (Meta+Ctrl+Alt+Shift+F5..F9) that toggles its popup.
// ponytail: applet ids from plasma-org.kde.plasma.desktop-appletsrc; they change if that panel is rebuilt.
Singleton {
    readonly property int network: 942
    readonly property int bluetooth: 953
    readonly property int brightness: 955
    readonly property int media: 956
    readonly property int clock: 947
    function toggle(id) {
        Quickshell.execDetached(["qdbus6", "org.kde.kglobalaccel", "/component/plasmashell",
            "org.kde.kglobalaccel.Component.invokeShortcut", "activate widget " + id])
    }
}
