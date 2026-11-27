import Quickshell
import Quickshell.Wayland
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import QtQuick
import "../akira"

// Grabbing xdg popup (KWin closes it on any outside click); the parent sets anchor.window/rect.
PopupWindow {
    id: menu
    property double closedAt: 0
    property int count: 0
    visible: false
    grabFocus: true

    // Click on the chevron while open: the grab already closed us, so don't reopen.
    function toggle() {
        if (visible) visible = false
        else if (Date.now() - closedAt > 250) visible = true
    }
    onVisibleChanged: if (!visible) closedAt = Date.now()

    implicitWidth: 5 * 30 + 4 * 8 + 28
    implicitHeight: 28 + Math.ceil((count + plasma.length) / 5) * 38 + 10

    // KDE applets that are not tray items: they live in a small Plasma panel hidden under the bar and open
    // their native popup through Plasma's "activate widget <id>" action.
    // ponytail: applet ids from plasma-org.kde.plasma.desktop-appletsrc (panel 964); they change if that panel is rebuilt.
    readonly property var plasma: [["bell", 965], ["clip", 966]]
    color: "transparent"

    CutPanel {
        anchors.fill: parent
        brackets: "main"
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
                model: menu.plasma
                delegate: Rectangle {
                    required property var modelData
                    width: 30; height: 30
                    color: "#1a1d27"
                    border.width: 1
                    border.color: ph.hovered ? Theme.red : Theme.line2
                    HoverHandler { id: ph }
                    Icon { anchors.centerIn: parent; name: parent.modelData[0]; size: 16; color: ph.hovered ? Theme.fg : Theme.dim }
                    MouseArea {
                        anchors.fill: parent
                        onClicked: {
                            menu.visible = false
                            Quickshell.execDetached(["qdbus6", "org.kde.kglobalaccel", "/component/plasmashell",
                                "org.kde.kglobalaccel.Component.invokeShortcut", "activate widget " + parent.modelData[1]])
                        }
                    }
                }
            }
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
