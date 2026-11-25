import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "akira"

// App launcher (replaces `rofi -show drun`). Toggled with `qs ipc call launcher toggle`.
// Keyboard focus is exclusive while open; a click outside the panel closes it.
Scope {
    id: root
    property bool open: false
    property int sel: 0
    property var results: []

    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .map(e => ({ id: e.id, name: e.name, genericName: e.genericName || "", keywords: e.keywords || [], icon: e.icon }))

    function refresh() { results = Logic.rankApps(input.text, apps); sel = 0 }
    function launch(id) {
        Quickshell.execDetached(["uwsm", "app", "--", id + ".desktop"])
        open = false
    }
    onOpenChanged: if (open) { input.text = ""; refresh(); input.forceActiveFocus() }

    IpcHandler {
        target: "launcher"
        function toggle(): void { root.open = !root.open }
        function open(): void { root.open = true }
        function close(): void { root.open = false }
    }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") ?? Quickshell.screens[0]
        visible: root.open
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "akira-launcher"
        color: "transparent"

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        CutPanel {
            anchors.centerIn: parent
            width: 640; height: 520
            tab: "RUN // 起動"
            tabRight: root.apps.length + " APPS"
            brackets: "main"
            MouseArea { anchors.fill: parent } // swallow clicks so they do not reach the catcher

            Item {
                anchors { fill: parent; topMargin: 34; leftMargin: 20; rightMargin: 20; bottomMargin: 20 }

                Rectangle {
                    id: field
                    width: parent.width; height: 40
                    color: "#0a0b10"; border.color: Theme.line2; border.width: 1
                    Icon { id: mag; name: "search"; color: Theme.dim; size: 18; x: 12; anchors.verticalCenter: parent.verticalCenter }
                    TextInput {
                        id: input
                        anchors { left: mag.right; leftMargin: 10; right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                        color: Theme.fg
                        selectionColor: Theme.red
                        font.family: Theme.display; font.pixelSize: 18
                        cursorDelegate: Rectangle { width: 2; color: Theme.cyan }
                        clip: true
                        onTextChanged: root.refresh()
                        Keys.onPressed: e => {
                            const n = root.results.length
                            if (e.key === Qt.Key_Escape) root.open = false
                            else if (e.key === Qt.Key_Down || (e.key === Qt.Key_Tab && !(e.modifiers & Qt.ShiftModifier))) root.sel = Math.max(0, Math.min(root.sel + 1, n - 1))
                            else if (e.key === Qt.Key_Up || e.key === Qt.Key_Backtab) root.sel = Math.max(root.sel - 1, 0)
                            else if ((e.key === Qt.Key_Return || e.key === Qt.Key_Enter) && n > 0) root.launch(root.results[root.sel].id)
                            else return
                            e.accepted = true
                        }
                    }
                }

                ListView {
                    id: list
                    anchors { top: field.bottom; topMargin: 10; left: parent.left; right: parent.right; bottom: parent.bottom }
                    clip: true
                    model: root.results
                    currentIndex: root.sel
                    boundsBehavior: Flickable.StopAtBounds
                    delegate: Item {
                        id: row
                        required property var modelData
                        required property int index
                        readonly property bool on: index === root.sel
                        width: list.width; height: 44
                        Rectangle { anchors.fill: parent; visible: row.on; color: "#1fe0262b" }
                        Rectangle { visible: row.on; width: 2; height: parent.height; color: Theme.red }
                        Image {
                            id: ico
                            x: 14; width: 28; height: 28; anchors.verticalCenter: parent.verticalCenter
                            source: Quickshell.iconPath(row.modelData.icon, true)
                            sourceSize: Qt.size(28, 28)
                            opacity: row.on ? 1 : 0.55
                        }
                        Text {
                            anchors { left: ico.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                            text: row.modelData.name
                            color: Theme.fg
                            font.family: Theme.display; font.pixelSize: 14
                        }
                        Text {
                            anchors { right: parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
                            text: row.modelData.genericName
                            color: Theme.dim
                            font.family: Theme.display; font.pixelSize: 11
                        }
                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            onPositionChanged: root.sel = row.index
                            onClicked: root.launch(row.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
