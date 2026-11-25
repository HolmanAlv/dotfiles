import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import "akira"
import "akira/logic.js" as Logic

// Alt+Tab window switcher, driven by binds.lua through `qs ipc call switcher next|prev|commit|cancel`
// (Alt+Tab enters the "switcher" submap: Tab / Shift+Tab move, releasing Alt commits, Escape cancels).
// Windows are listed most recently focused first. A tap (commit within 150 ms) switches to the previous
// window without showing the panel. The panel takes no keyboard focus: every key goes through Hyprland binds.
Scope {
    id: root
    property var history: []   // window addresses, most recently focused first
    property var list: []      // toplevels in MRU order while active, [] otherwise
    property int sel: -1
    property bool active: false
    property bool shown: false
    property double commitAt: 0 // a commit that arrived before its `next` (two qs processes racing on a fast tap)

    function remember() {
        const t = Hyprland.activeToplevel
        if (t) history = [t.address].concat(history.filter(a => a !== t.address)).slice(0, 50)
    }
    Component.onCompleted: remember()
    Connections {
        target: Hyprland
        function onActiveToplevelChanged() { root.remember() }
    }

    function minimized(t) { return !!t.workspace && t.workspace.name.startsWith("special") }
    function appClass(t) { return (t.wayland && t.wayland.appId) || (t.lastIpcObject && t.lastIpcObject.class) || "" }

    function step(d) {
        if (!active) {
            // Quickshell can keep a closed window around (no Wayland handle, missing from the last
            // refreshToplevels): only list windows Hyprland still reported. Dock.qml keeps the refresh going.
            const ts = Hyprland.toplevels.values.filter(t => t.lastIpcObject && t.lastIpcObject.address)
            const act = Hyprland.activeToplevel
            const order = Logic.mruOrder(ts.map(t => t.address), (act ? [act.address] : []).concat(history))
            const all = order.map(a => ts.find(t => t.address === a))
            list = all.filter(t => !minimized(t)).concat(all.filter(t => minimized(t))) // minimized last: a tap never undoes Alt+F9
            if (!list.length) return
            active = true
            sel = 0
            showTimer.restart()
        } else {
            shown = list.length > 1 // a second Tab means the user is choosing: show now
        }
        sel = Logic.nextIndex(sel, list.length, d)
        watchdog.restart()
        if (Date.now() - commitAt < 300) commit() // the tap's commit got here first
    }

    function close() {
        active = false; shown = false; showTimer.stop(); watchdog.stop(); list = []; sel = -1
    }

    // Same dispatches as Dock.qml focus(): restore from special:min, focus (switches workspace), raise.
    function commit() {
        if (!active) { commitAt = Date.now(); return } // honoured only by a `next` within 300 ms
        const t = list[sel]
        close()
        commitAt = 0
        if (!t || (t === Hyprland.activeToplevel && !minimized(t))) return // a focused window in a shown special:min still gets restored
        const addr = `address:0x${t.address}`
        // Restore into the monitor's regular workspace, resolved by Hyprland's Lua: Quickshell reports
        // special:min as the active workspace while it is shown.
        if (minimized(t))
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = hl.get_active_monitor().active_workspace.id, window = "${addr}" })`)
        Hyprland.dispatch(`hl.dsp.focus({ window = "${addr}" })`)
        Hyprland.dispatch(`hl.dsp.window.alter_zorder({ mode = "top", window = "${addr}" })`)
    }

    Timer { id: showTimer; interval: 150; onTriggered: root.shown = root.list.length > 1 }
    // A lost commit/cancel (swallowed key release) must not leave the submap or the overlay stuck.
    Timer {
        id: watchdog
        interval: 10000
        onTriggered: { Hyprland.dispatch(`hl.dsp.submap("reset")`); root.close() }
    }

    IpcHandler {
        target: "switcher"
        function next(): void { root.step(1) }
        function prev(): void { root.step(-1) }
        function commit(): void { root.commit() }
        function cancel(): void { root.close() }
    }

    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") ?? Quickshell.screens[0]
        visible: root.shown
        // no anchors: layer shell centers the window on the screen
        implicitWidth: panel.width
        implicitHeight: panel.height
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "akira-switcher"
        color: "transparent"

        CutPanel {
            id: panel
            readonly property int cols: Math.max(1, Math.min(root.list.length, 8))
            width: grid.width + 40
            height: grid.height + 64
            tab: "SWITCH // 切替"

            Grid {
                id: grid
                x: 20; y: 44
                columns: panel.cols
                spacing: 10
                Repeater {
                    model: root.shown ? root.list : [] // cards (and their captures) exist only while visible
                    delegate: Item {
                        id: card
                        required property var modelData
                        required property int index
                        readonly property bool on: index === root.sel
                        readonly property bool thumb: !!modelData && !!modelData.wayland && !root.minimized(modelData)
                            && !(modelData.lastIpcObject && modelData.lastIpcObject.mapped === false)
                        readonly property string cls: modelData ? root.appClass(modelData) : ""
                        readonly property var entry: (DesktopEntries.applications.values, DesktopEntries.heuristicLookup(cls))
                        readonly property string icon: Quickshell.iconPath(entry ? entry.icon : cls, "application-x-executable")
                        width: 252; height: 192

                        Rectangle {
                            anchors.fill: parent
                            color: card.on ? "#1fe0262b" : "transparent"
                            border.color: card.on ? Theme.red : Theme.line2
                            border.width: card.on ? 2 : 1
                        }
                        Item {
                            id: thumbArea
                            x: 6; y: 6; width: 240; height: 150
                            ScreencopyView {
                                id: shot
                                anchors.centerIn: parent
                                width: implicitWidth; height: implicitHeight
                                captureSource: card.thumb ? card.modelData.wayland : null
                                live: false
                                constraintSize: Qt.size(240, 150)
                            }
                            IconImage { // minimized, unmapped or capture failed
                                anchors.centerIn: parent
                                visible: !shot.hasContent
                                implicitSize: 64
                                source: card.icon
                            }
                        }
                        Row {
                            x: 8; y: 162
                            spacing: 6
                            IconImage { implicitSize: 20; source: card.icon; anchors.verticalCenter: parent.verticalCenter }
                            Text {
                                width: 236 - 26
                                anchors.verticalCenter: parent.verticalCenter
                                text: card.modelData ? card.modelData.title : ""
                                elide: Text.ElideRight
                                color: card.on ? Theme.fg : Theme.dim
                                font.family: Theme.display; font.pixelSize: 13
                            }
                        }
                    }
                }
            }
        }
    }
}
