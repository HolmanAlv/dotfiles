import Quickshell.Hyprland
import QtQuick
import "../akira"

Row {
    id: root
    spacing: 6
    readonly property int focusedId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property var occupied: Hyprland.workspaces.values.filter(w => w.toplevels.values.length > 0).map(w => w.id)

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
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${cell.wsId} })`)
            }
        }
    }
}
