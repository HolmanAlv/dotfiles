import Quickshell
import QtQuick
import "../akira"

// Disks & Devices popup: removable drives with size/use; a selected row shows OPEN, MOUNT/UNMOUNT, SAFELY REMOVE.
StatusMenu {
    id: menu
    property var drives
    property var sel: null
    readonly property var list: drives ? drives.list : []

    tab: "DEVICES // 装置"
    tabRight: list.length + (list.length === 1 ? " DRIVE" : " DRIVES")
    implicitWidth: 380
    bodyHeight: Math.max(38, col.height + 6)

    Column {
        id: col
        x: 16; y: 32; width: parent.width - 32; spacing: 4
        Text { visible: menu.list.length === 0; text: "NO REMOVABLE DEVICES"; height: 24
               color: Theme.dim; font.family: Theme.display; font.pixelSize: 12; font.letterSpacing: 2 }
        Repeater {
            model: menu.list
            delegate: Column {
                id: row
                required property var modelData
                readonly property var d: modelData
                readonly property bool open: !!menu.sel && menu.sel.path === d.path
                width: col.width; spacing: 4
                MenuRow {
                    icon: "drive"
                    label: row.d.label
                    info: row.d.mount ? Logic.fmtBytes(row.d.used) + " / " + Logic.fmtBytes(row.d.size) : Logic.fmtBytes(row.d.size)
                    active: row.open
                    onClicked: menu.sel = row.open ? null : row.d
                    // used space, like KDE's free-space bar
                    Rectangle { visible: !!row.d.mount; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 32; rightMargin: 10; bottomMargin: 3 }
                                height: 2; color: Theme.line2
                                Rectangle { width: parent.width * Math.min(1, row.d.used / Math.max(1, row.d.size)); height: 2; color: Theme.dim } }
                }
                Row {
                    visible: row.open
                    x: 32; spacing: 6; height: visible ? 24 : 0
                    MenuBtn { label: "OPEN"; onClicked: { menu.drives.open(row.d); menu.visible = false } }
                    MenuBtn { label: row.d.mount ? "UNMOUNT" : "MOUNT"; onClicked: row.d.mount ? menu.drives.unmount(row.d) : menu.drives.mount(row.d) }
                    MenuBtn { label: "SAFELY REMOVE"; onClicked: { menu.drives.eject(row.d); menu.sel = null } }
                }
            }
        }
    }
}
