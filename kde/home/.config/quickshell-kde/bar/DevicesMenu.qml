import Quickshell
import QtQuick
import "../akira"

// Disks & Devices popup like KDE's: click a drive to open it in the file manager, the eject button safely
// removes its disk, right click opens a menu with the other actions. Fixed height (a popup that resizes while
// shown vanishes), so actions live in a child popup instead of expanding rows.
StatusMenu {
    id: menu
    property var drives
    readonly property var list: drives ? drives.list : []
    property var ctx: null   // right-click menu: { d, item, x, y }

    tab: "DEVICES // 装置"
    tabRight: list.length + (list.length === 1 ? " DRIVE" : " DRIVES")
    implicitWidth: 380
    // Fixed height: a popup that resizes while shown vanishes (KWin), and ejecting drops a row with it open.
    // ponytail: more than maxRows drives overflow the panel; add a Flickable if that ever happens.
    readonly property int maxRows: 4
    bodyHeight: maxRows * 34 + 6

    Column {
        id: col
        x: 16; y: 32; width: parent.width - 32; spacing: 4
        Text { visible: menu.list.length === 0; text: "NO REMOVABLE DEVICES"; height: 30; verticalAlignment: Text.AlignVCenter
               color: Theme.dim; font.family: Theme.display; font.pixelSize: 12; font.letterSpacing: 2 }
        Repeater {
            model: menu.list
            delegate: MenuRow {
                id: row
                required property var modelData
                readonly property var d: modelData
                icon: "drive"
                label: d.label
                info: d.mount ? Logic.fmtBytes(d.used) + " / " + Logic.fmtBytes(d.size) : Logic.fmtBytes(d.size)
                extraIcon: "eject"
                active: !!menu.ctx && menu.ctx.d.path === d.path
                onClicked: { menu.drives.open(d); menu.visible = false }
                // used space, like KDE's free-space bar
                Rectangle { visible: !!row.d.mount; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 32; rightMargin: 34; bottomMargin: 3 }
                            height: 2; color: Theme.line2
                            Rectangle { width: parent.width * Math.min(1, row.d.used / Math.max(1, row.d.size)); height: 2; color: Theme.dim } }
                MouseArea {   // right click anywhere on the row: actions menu at the pointer
                    anchors.fill: parent; acceptedButtons: Qt.RightButton
                    onClicked: m => menu.ctx = { d: row.d, item: row, x: m.x, y: m.y }
                }
                Item {   // quick safely-remove button over the row's eject icon
                    anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
                    width: 30
                    Rectangle { anchors { fill: parent; margins: 3 } color: ej.hovered ? "#22e0262b" : "transparent" }
                    Icon { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                           visible: ej.hovered; name: "eject"; size: 12; color: Theme.red }
                    HoverHandler { id: ej }
                    MouseArea { anchors.fill: parent; onClicked: menu.drives.eject(row.d) }
                }
            }
        }
    }

    PopupWindow {
        id: ctxMenu
        readonly property var d: menu.ctx ? menu.ctx.d : null
        // [label, action(drive), closes the main popup, hidden]; the drive is passed in because closing
        // the menu clears `d` before the action runs.
        readonly property var actions: !d ? [] : [
            ["OPEN IN FILE MANAGER", x => menu.drives.open(x), true],
            ["OPEN IN TERMINAL", x => menu.drives.terminal(x), true],
            ["COPY PATH", x => menu.drives.copyPath(x), false, !d.mount],
            [d.mount ? "UNMOUNT" : "MOUNT", x => x.mount ? menu.drives.unmount(x) : menu.drives.mount(x), false],
            ["SAFELY REMOVE", x => menu.drives.eject(x), false]
        ].filter(a => !a[3])
        visible: !!menu.ctx
        grabFocus: !Popups.noGrab
        onVisibleChanged: if (!visible) menu.ctx = null
        anchor.item: menu.ctx ? menu.ctx.item : col
        anchor.rect.x: menu.ctx ? menu.ctx.x : 0
        anchor.rect.y: menu.ctx ? menu.ctx.y : 0
        implicitWidth: 210; implicitHeight: items.height + 10
        color: "transparent"
        Rectangle {
            anchors.fill: parent; color: "#0b0c11"; border { width: 1; color: Theme.line2 }
            Rectangle { width: 2; height: parent.height; color: Theme.red }
            Column {
                id: items
                x: 5; y: 5; width: parent.width - 10
                Repeater {
                    model: ctxMenu.actions
                    delegate: Rectangle {
                        required property var modelData
                        width: items.width; height: 26
                        color: h.hovered ? "#14161f" : "transparent"
                        HoverHandler { id: h }
                        Text { x: 10; anchors.verticalCenter: parent.verticalCenter; text: parent.modelData[0]
                               color: h.hovered ? Theme.red : Theme.fg; font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 1.5 }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: { const a = parent.modelData, d = ctxMenu.d; menu.ctx = null; a[1](d); if (a[2]) menu.visible = false }
                        }
                    }
                }
            }
        }
    }
}
