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
    readonly property int ttl: 10000   // fixed, expireTimeout is ignored
    property var deadlines: ({})       // notification id -> expiry time (ms); clock starts at arrival, queued ones too
    property var hovered: ({})         // notification id -> true while the pointer is on its popup (deadline slides)

    function setHover(n, on) { if (on) hovered[n.id] = true; else delete hovered[n.id] }

    // One timer for every popup: expires what is past its deadline, slides the deadline of hovered ones.
    Timer {
        interval: 250; repeat: true; running: root.popups.length > 0
        onTriggered: {
            const now = Date.now()
            for (const n of root.popups.slice()) {
                if (root.hovered[n.id]) root.deadlines[n.id] += interval
                else if (now >= root.deadlines[n.id]) n.expire()
            }
        }
    }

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
            const entry = { id: n.id, appName: n.appName, summary: n.summary, body: n.body,
                            urgency: n.urgency, time: Date.now() }
            const refresh = () => {  // replaces_id updates the same object in place (signals below) or re-emits it
                if (!root.popups.includes(n)) return
                root.deadlines[n.id] = Date.now() + root.ttl
                root.history = root.history.map(h => h.id === n.id
                    ? { id: n.id, appName: n.appName, summary: n.summary, body: n.body, urgency: n.urgency, time: Date.now() } : h)
            }
            if (root.popups.includes(n)) { refresh(); return }
            root.history = [entry].concat(root.history).slice(0, 50)
            root.unread++
            if (root.dnd) { n.dismiss(); return }
            n.summaryChanged.connect(refresh); n.bodyChanged.connect(refresh)
            root.deadlines[n.id] = Date.now() + root.ttl
            root.popups = [n].concat(root.popups)
            n.closed.connect(() => {
                root.popups = root.popups.filter(p => p !== n)
                delete root.deadlines[n.id]; delete root.hovered[n.id]
            })
        }
    }
}
