import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import "../akira"

// Shared shell of the status menus: layer-shell window under `target`, closed by an outside click
// (same reason as TrayMenu: xdg popups do not clear HyprlandFocusGrab).
PanelWindow {
    id: menu
    property Item target
    property string tab
    property string tabRight
    property int bodyHeight: 100
    default property alias content: panel.content
    property double closedAt: 0
    visible: false
    onVisibleChanged: if (!visible) closedAt = Date.now()

    function toggle() {
        if (visible) { visible = false; return }
        if (Date.now() - closedAt < 250) return
        const x = target.mapToItem(null, target.width / 2, 0).x - implicitWidth / 2
        const max = (screen ? screen.width : 99999) - implicitWidth - 6
        margins.left = Math.max(6, Math.min(max, x))
        visible = true
    }

    anchors { top: true; left: true }
    margins.top: Theme.barHeight + 4
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    implicitWidth: 330
    implicitHeight: bodyHeight + 58
    color: "transparent"

    HyprlandFocusGrab { windows: [menu]; active: menu.visible; onCleared: menu.visible = false }

    CutPanel {
        id: panel
        anchors.fill: parent
        brackets: "main"
        tab: menu.tab
        tabRight: menu.tabRight
    }
}
