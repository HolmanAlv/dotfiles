pragma Singleton
import Quickshell
import QtQuick

// One bar popup open at a time. Loaders are bar/PopupLoader.
Singleton {
    property var current: null
    property bool noGrab: false   // set by the bar's IpcHandler for the popup it opens
    function toggle(l) {
        if (l.active) { l.close(); return }
        if (Date.now() - l.closedAt < 250) return   // the click that just dismissed it
        if (current && current !== l) current.close()
        current = l
        l.active = true
        noGrab = false
    }
}
