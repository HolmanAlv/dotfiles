import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects
import "akira"
import "akira/logic.js" as Logic

// Vertical dock on the right edge, drawn over windows (reserves no space).
// "Dodge windows" like Plasma: hidden while a window on the visible workspace overlaps it,
// shown again when the pointer hits the right edge, hidden again when the pointer leaves it.
// Pinned apps + open apps. Click: launch / focus + raise / cycle windows / restore from special:min.
// Middle click: new instance. Red squares = open windows; faded = minimized.
// One always-mapped layer window; the content slides in/out on x and the input mask follows it,
// so a hidden dock only catches the 1 px edge strip and clicks pass through everywhere else.
Scope {
    id: root
    property ShellScreen screen

    // Desktop entry IDs, edit to taste.
    readonly property var pinned: ["kitty", "org.kde.dolphin", "brave-origin", "zen", "google-chrome",
                                   "org.xfce.mousepad", "discord", "steam", "unityhub"]

    function appId(t) {
        const c = (t.wayland && t.wayland.appId) || (t.lastIpcObject && t.lastIpcObject.class) || ""
        if (!c) return ""
        const e = DesktopEntries.heuristicLookup(c)
        return e ? e.id : c
    }
    function minimized(t) { return t.workspace && t.workspace.name.startsWith("special") }

    readonly property var apps: {
        DesktopEntries.applications.values // re-run once entries load (they load async)
        const groups = {}
        const order = pinned.slice()
        for (const t of Hyprland.toplevels.values) {
            const id = appId(t)
            if (!id) continue
            if (!groups[id]) groups[id] = []
            groups[id].push(t)
            if (!order.includes(id)) order.push(id)
        }
        return order.map(id => ({ id: id, windows: groups[id] || [] }))
    }

    function launch(id) { Quickshell.execDetached(["uwsm", "app", "--", id + ".desktop"]) }

    function focus(windows) {
        const active = Hyprland.activeToplevel
        const i = windows.indexOf(active)
        const t = windows[(i + 1) % windows.length] // not focused -> first; focused -> next one
        const addr = `address:0x${t.address}`
        if (minimized(t) && Hyprland.focusedWorkspace)
            Hyprland.dispatch(`hl.dsp.window.move({ workspace = ${Hyprland.focusedWorkspace.id}, window = "${addr}" })`)
        Hyprland.dispatch(`hl.dsp.focus({ window = "${addr}" })`)
        Hyprland.dispatch(`hl.dsp.window.alter_zorder({ mode = "top", window = "${addr}" })`) // raise floating windows too
    }

    // --- dodge windows ---
    readonly property int dockWidth: 52
    readonly property int dockHeight: col.height + 16
    readonly property var hmon: Hyprland.monitorFor(screen)
    readonly property bool fullscreen: {
        const ws = hmon && hmon.activeWorkspace
        return !!ws && ws.toplevels.values.some(t => t.lastIpcObject && t.lastIpcObject.fullscreen > 0)
    }

    // Window geometry (lastIpcObject) only updates on refresh; Hyprland sends no event while a floating
    // window is dragged or resized, so poll too. ponytail: 2 Hz poll, go event-only if Hyprland adds geometry events.
    Component.onCompleted: Hyprland.refreshToplevels() // the list is otherwise empty for a few seconds
    Timer { interval: 500; running: true; repeat: true; onTriggered: Hyprland.refreshToplevels() }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (/window|float|fullscreen|workspace/.test(event.name)) Hyprland.refreshToplevels()
        }
    }

    readonly property bool covered: {
        const m = hmon, ws = m && m.activeWorkspace
        if (!ws) return false
        const x = m.x + m.width - dockWidth, y = m.y + (m.height - dockHeight) / 2
        return ws.toplevels.values.some(t => {
            const o = t.lastIpcObject
            return o && o.at && o.size && !o.hidden
                && o.at[0] < x + dockWidth && o.at[0] + o.size[0] > x
                && o.at[1] < y + dockHeight && o.at[1] + o.size[1] > y
        })
    }
    property bool revealed: false
    readonly property bool shown: Logic.dockShouldShow(covered, revealed, fullscreen)
    Timer { id: hideTimer; interval: 600; onTriggered: if (!hover.hovered) root.revealed = false }

    PanelWindow {
        id: dock
        screen: root.screen
        anchors.right: true
        exclusionMode: ExclusionMode.Ignore // over windows, no reserved space
        WlrLayershell.namespace: "dock"
        implicitWidth: root.dockWidth
        implicitHeight: root.dockHeight
        color: "transparent"
        mask: Region { item: root.shown ? content : edgeStrip }

        // 1 px hover strip on the right edge (only receives input while the dock is hidden)
        Item {
            id: edgeStrip
            anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
            width: 1
            HoverHandler {
                enabled: !root.fullscreen
                onHoveredChanged: if (hovered) { root.revealed = true; hideTimer.restart() } // hides again if the pointer never reaches the dock
            }
        }

        Item {
            id: content
            width: root.dockWidth
            height: parent.height
            x: root.shown ? 0 : root.dockWidth
            Behavior on x { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

            HoverHandler {
                id: hover
                onHoveredChanged: if (!hovered && root.revealed) hideTimer.restart()
            }

            // right edge touches the screen: only the top-left is cut, bottom-left gets the red bracket
            CutPanel {
                anchors.fill: parent
                chamfer: 14
                borderColor: "#88e0262b"
                cutsOverride: ({ tl: true, tr: false, br: false, bl: false })
                bracketCorners: ["bl"]
            }

            Column {
                id: col
                anchors.centerIn: parent
                spacing: 7
                Repeater {
                    model: root.apps
                    delegate: Item {
                        id: cell
                        required property var modelData
                        readonly property var entry: (DesktopEntries.applications.values, DesktopEntries.byId(modelData.id) || DesktopEntries.heuristicLookup(modelData.id))
                        readonly property bool focused: modelData.windows.indexOf(Hyprland.activeToplevel) >= 0
                        width: 40; height: 30

                        Rectangle { anchors.fill: parent; color: "#1ce0262b"; visible: cell.focused }
                        IconImage {
                            anchors.centerIn: parent
                            implicitSize: 26
                            opacity: cell.focused || mouse.containsMouse ? 1 : 0.55
                            source: Quickshell.iconPath(cell.entry ? cell.entry.icon : cell.modelData.id, "application-x-executable")
                        }
                        Column { // window indicators on the screen-edge side
                            anchors { verticalCenter: parent.verticalCenter; right: parent.right; rightMargin: 1 }
                            spacing: 2
                            Repeater {
                                model: cell.modelData.windows.slice(0, 3)
                                delegate: Rectangle {
                                    required property var modelData
                                    width: 4; height: 4
                                    color: Theme.red
                                    opacity: root.minimized(modelData) ? 0.35 : 1
                                }
                            }
                        }
                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                            onClicked: mouse => {
                                if (mouse.button === Qt.MiddleButton || !cell.modelData.windows.length) root.launch(cell.modelData.id)
                                else root.focus(cell.modelData.windows)
                            }
                        }
                    }
                }
            }
        }
    }
}
