import Quickshell
import Quickshell.Wayland
import QtQuick
import "../akira"

// Shared shell of the status menus: grabbing xdg popup under `target`; KWin closes it on any outside click.
PopupWindow {
    id: menu
    property Item target
    property string tab
    property string tabRight
    property int bodyHeight: 100
    default property alias content: panel.content
    // Instantiated by a LazyLoader on click and destroyed on `dismissed`.
    signal dismissed
    visible: false
    onVisibleChanged: if (!visible) dismissed()
    // Opened from IPC there is no input serial for a grab: those popups show without one.
    Component.onCompleted: { grabFocus = !Popups.noGrab; visible = true }

    anchor.item: target
    anchor.rect.x: (target.width - implicitWidth) / 2
    anchor.rect.y: Theme.barHeight + 4
    implicitWidth: 330
    implicitHeight: bodyHeight + 58
    color: "transparent"

    CutPanel {
        id: panel
        anchors.fill: parent
        brackets: "main"
        fillColor: "#0b0c11"   // opaque: KWin has no blur behind it
        tab: menu.tab
        tabRight: menu.tabRight
    }
}
