import Quickshell
import Quickshell.Io
import QtQuick
import "../akira"

// Plasma virtual desktops 1-4. One long-running process prints the current desktop number at start
// and again on every KWin currentChanged signal (no polling).
Row {
    id: root
    spacing: 6
    property int focusedId: 1
    readonly property var occupied: []   // KWin gives no per-desktop window list without a script

    Process {
        id: watch
        running: true
        command: ["sh", "-c", "qdbus6 org.kde.KWin /KWin org.kde.KWin.currentDesktop; "
            + "dbus-monitor --session \"type='signal',path='/VirtualDesktopManager',member='currentChanged'\" "
            + "| while read -r l; do case $l in *member=currentChanged*) qdbus6 org.kde.KWin /KWin org.kde.KWin.currentDesktop;; esac; done"]
        stdout: SplitParser { onRead: data => { const n = parseInt(data); if (n > 0) root.focusedId = n } }
        onRunningChanged: if (!running) restart.start()
    }
    Timer { id: restart; interval: 2000; onTriggered: watch.running = true }

    Repeater {
        model: 4
        delegate: Item {
            id: cell
            required property int index
            readonly property int wsId: index + 1
            readonly property string st: Logic.wsState(wsId, root.focusedId, root.occupied)
            width: 10; height: Theme.barHeight
            Rectangle {
                anchors.centerIn: parent
                width: cell.st === "active" ? 10 : 8
                height: width
                color: cell.st === "active" ? Theme.red : cell.st === "occupied" ? "#8a909c" : "transparent"
                border.width: cell.st === "empty" ? 1 : 0
                border.color: "#4a4f60"
            }
            MouseArea {
                anchors.fill: parent
                onClicked: Quickshell.execDetached(["qdbus6", "org.kde.KWin", "/KWin", "org.kde.KWin.setCurrentDesktop", String(cell.wsId)])
            }
        }
    }
}
