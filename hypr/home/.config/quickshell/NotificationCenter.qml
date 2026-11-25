import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import QtQuick

// Notification daemon (replaces mako): live popups, a 50-entry history, unread count and DND.
Scope {
    id: root
    property var popups: []      // live Notification objects, newest first (the popup window shows 4)
    property var history: []     // plain snapshots, newest first, max 50
    property int unread: 0
    property bool dnd: false

    function dismissAll() { for (const n of popups.slice()) n.dismiss() }
    function clearHistory() { history = []; unread = 0 }
    function markRead() { unread = 0 }

    IpcHandler {
        target: "notifications"
        function dismissAll(): void { root.dismissAll() }
        function toggleDnd(): void { root.dnd = !root.dnd }
    }

    NotificationServer {
        keepOnReload: true
        actionsSupported: true
        imageSupported: true
        bodyMarkupSupported: true
        persistenceSupported: true
        onNotification: n => {
            n.tracked = true
            root.history = [{ appName: n.appName, summary: n.summary, body: n.body,
                              urgency: n.urgency, time: Date.now() }].concat(root.history).slice(0, 50)
            root.unread++
            if (root.dnd) { n.dismiss(); return }
            root.popups = [n].concat(root.popups)
            n.closed.connect(() => root.popups = root.popups.filter(p => p !== n))
        }
    }
}
