import Quickshell
import QtQuick
import "../akira"

// A bar popup that exists only while open. The menu inside calls close() from its onDismissed.
LazyLoader {
    id: l
    property double closedAt: 0
    function toggle() { Popups.toggle(l) }
    function close() {
        closedAt = Date.now()
        active = false
        if (Popups.current === l) Popups.current = null
    }
}
