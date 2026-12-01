import Quickshell
import Quickshell.Io
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import QtQuick
import "akira"
import "bar"

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    // "dock" makes KWin treat it like the Plasma panel; the desktop slide paints docks on top, so the
    // panel no longer flashes over the bar while switching desktops.
    WlrLayershell.namespace: "dock"
    color: "transparent"

    Sensors { id: sensors }
    // Read here (not inside the lazy popup) so the StatusNotifierWatcher is registered at startup.
    readonly property int trayCount: SystemTray.items.values.length

    Rectangle {
        anchors.fill: parent
        color: Theme.panel
        Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 2; color: Theme.red }
    }

    // Left: tag, workspaces (KWin gives Quickshell no window list, so no active window title)
    Row {
        id: left
        anchors { left: parent.left; top: parent.top; bottom: parent.bottom }
        spacing: 12
        Tag {
            text: Logic.hostTag(ws.focusedId)
            height: Theme.barHeight
            fontSize: 14
            MouseArea { anchors.fill: parent; onClicked: Quickshell.execDetached(["akira-launcher"]) }
        }
        Workspaces { id: ws; anchors.verticalCenter: parent.verticalCenter }
    }
    // Center: clock
    ClockCenter { id: clock; screen: bar.screen; anchors.horizontalCenter: parent.horizontalCenter }

    // Right (on screen: sensors | status | chevron)
    Row {
        anchors { right: parent.right; rightMargin: 6; top: parent.top; bottom: parent.bottom }
        spacing: 0
        SensorItem {
            icon: "cpu"; ratio: sensors.cpu / 100
            valueText: Math.round(sensors.cpu) + "%"
            lvl: Logic.level(sensors.cpu, 75, 90)
            tip: "CPU  " + Math.round(sensors.cpu) + "%"
        }
        SensorItem {
            icon: "ram"; ratio: sensors.mem.ratio
            valueText: sensors.mem.usedGiB.toFixed(1) + "G"
            lvl: Logic.level(sensors.mem.ratio * 100, 75, 90)
            tip: "RAM  " + sensors.mem.usedGiB.toFixed(1) + " / " + sensors.mem.totalGiB.toFixed(1) + " G"
        }
        SensorItem {   // NVIDIA VRAM in use
            readonly property real vr: sensors.gpu ? sensors.gpu.vramUsedMiB / sensors.gpu.vramTotalMiB : 0
            icon: "gpu"; ratio: vr
            valueText: sensors.gpu ? (sensors.gpu.vramUsedMiB / 1024).toFixed(1) + "G" : "--"
            lvl: Logic.level(vr * 100, 75, 90)
            tip: sensors.gpu ? "VRAM  " + sensors.gpu.vramUsedMiB + " / " + sensors.gpu.vramTotalMiB + " MiB  ·  " + sensors.gpu.temp + "°" : "GPU  n/a"
        }
        Divider {}
        Item {   // Tiling on/off for this desktop, same as Meta+Alt+T; lit while the desktop tiles
            id: tile
            property bool on: false
            width: 26; height: Theme.barHeight
            Rectangle { anchors.fill: parent; visible: tile.on; color: "#22e0262b"
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 2; color: Theme.red } }
            Icon { anchors.centerIn: parent; name: "tile"; size: 16; color: tile.on || tl.containsMouse ? Theme.red : "#c9ccd5" }
            MouseArea {
                id: tl
                anchors.fill: parent; hoverEnabled: true
                onClicked: Quickshell.execDetached(["qdbus6", "org.kde.kglobalaccel", "/component/kwin",
                    "org.kde.kglobalaccel.Component.invokeShortcut", "Tiling: toggle"])
            }
            // The KWin script "tiling" reports its state as a no-op NameHasOwner("akira.tiling.on|off") call
            Process {
                running: true
                command: ["dbus-monitor", "--session", "type='method_call',member='NameHasOwner',arg0namespace='akira.tiling'"]
                stdout: SplitParser {
                    onRead: line => {
                        if (line.includes('"akira.tiling.on"')) tile.on = true
                        else if (line.includes('"akira.tiling.off"')) tile.on = false
                    }
                }
            }
        }
        Divider {}
        StatusIcons { id: status; screen: bar.screen }
        Divider {}
        Item {   // Akira power menu (lock, suspend, log out, reboot, shut down), same as Ctrl+Alt+Del
            width: 26; height: Theme.barHeight
            Icon { anchors.centerIn: parent; name: "shutdown"; size: 16; color: pwr.containsMouse ? Theme.red : "#c9ccd5" }
            MouseArea {
                id: pwr
                anchors.fill: parent; hoverEnabled: true
                onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/akira-power"])
            }
        }
        Item {
            id: chev
            width: 26; height: Theme.barHeight
            Rectangle { anchors.fill: parent; visible: tray.visible; color: "#22e0262b"
                Rectangle { anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 2; color: Theme.red } }
            Icon {
                anchors.centerIn: parent; name: "chev"; size: 16
                color: tray.visible ? Theme.red : "#c9ccd5"
                rotation: tray.visible ? 180 : 0
            }
            MouseArea { anchors.fill: parent; onClicked: tray.toggle() }
        }
    }
    // `qs -p ~/.config/quickshell-kde ipc call bar popup <wifi|bluetooth|brightness|media|audio|devices|battery|calendar>`
    IpcHandler {
        target: "bar"
        // The popup reads noGrab while it is created inside the call; reset on every path (a close or an unknown name too)
        function popup(name: string): void {
            Popups.noGrab = true
            if (name === "calendar") clock.toggleCalendar(); else status.popup(name)
            Popups.noGrab = false
        }
    }
    TrayMenu {
        id: tray
        count: bar.trayCount
        anchor.window: bar
        anchor.rect.x: bar.width - implicitWidth - 6
        anchor.rect.y: Theme.barHeight + 4
    }

    component Divider: Item {
        width: 9; height: Theme.barHeight
        Rectangle { anchors.centerIn: parent; width: 1; height: 14; color: Theme.line2 }
    }
}
