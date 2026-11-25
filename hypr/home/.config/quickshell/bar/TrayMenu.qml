import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import "../akira"

// A layer-shell window, not a PopupWindow: HyprlandFocusGrab does not clear on outside clicks for xdg popups.
PanelWindow {
    id: menu
    property double closedAt: 0
    property int count: 0
    // The item's context menu is a popup of this window: while it is up the grab must be off, or the grab
    // would close this window (and with it the menu) as soon as the menu takes focus.
    property bool menuOpen: false
    visible: false

    // Click on the chevron while open: the grab already closed us, so don't reopen.
    function toggle() {
        if (visible) visible = false
        else if (Date.now() - closedAt > 250) visible = true
    }
    onVisibleChanged: if (!visible) { closedAt = Date.now(); menuOpen = false }

    anchors { top: true; right: true }
    margins { top: Theme.barHeight + 4; right: 6 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    implicitWidth: 5 * 30 + 4 * 8 + 28
    implicitHeight: 28 + Math.max(1, Math.ceil(count / 5)) * 38 + 10
    color: "transparent"

    HyprlandFocusGrab {
        windows: [menu]
        active: menu.visible && !menu.menuOpen
        onCleared: menu.visible = false
    }

    CutPanel {
        anchors.fill: parent
        brackets: "main"
        HoverHandler { onHoveredChanged: if (hovered) menu.menuOpen = false }  // pointer back after the menu: re-arm the grab
        borderColor: Qt.alpha(Theme.red, 0.4)
        borderWidth: 1
        Text {
            x: 16; y: 12
            text: `TRAY // ${menu.count}`
            color: Theme.dim
            font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 2
        }
        Text {
            anchors { right: parent.right; rightMargin: 16 }
            y: 11
            text: "常駐"
            color: Theme.cyan
            font.family: Theme.jp; font.pixelSize: 11
        }
        Grid {
            x: 14; y: 34
            columns: 5; spacing: 8
            Repeater {
                model: SystemTray.items
                delegate: Rectangle {
                    id: cell
                    required property var modelData
                    width: 30; height: 30
                    color: "#1a1d27"
                    border.width: 1
                    border.color: hover.hovered ? Theme.red : Theme.line2
                    HoverHandler { id: hover }
                    IconImage {
                        anchors.centerIn: parent
                        implicitSize: 18
                        source: cell.modelData.icon
                        opacity: hover.hovered ? 1 : 0.6
                    }
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: mouse => {
                            const item = cell.modelData
                            if (mouse.button === Qt.MiddleButton) item.secondaryActivate()
                            else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                                if (item.hasMenu) {
                                    const p = cell.mapToItem(null, 0, cell.height)
                                    menu.menuOpen = true
                                    item.display(menu, p.x, p.y)
                                }
                            } else item.activate()
                        }
                        onWheel: wheel => cell.modelData.scroll(wheel.angleDelta.y, false)
                    }
                }
            }
        }
    }
}
