import Quickshell
import Quickshell.Services.SystemTray
import QtQuick
import "akira"
import "bar"

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: Theme.barHeight
    color: "transparent"

    Sensors { id: sensors }
    // Read here (not inside the lazy popup) so the StatusNotifierWatcher is registered at startup.
    readonly property int trayCount: SystemTray.items.values.length

    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.alpha(Theme.poster, 0.95) }
            GradientStop { position: 0.30; color: "#1a0506" }
            GradientStop { position: 0.42; color: Theme.panelAlpha }
            GradientStop { position: 1; color: Theme.panelAlpha }
        }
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
        SensorItem {
            icon: "gpu"
            valueText: sensors.gpu ? sensors.gpu.temp + "°" : "--"
            lvl: sensors.gpu ? Logic.level(sensors.gpu.temp, 80, 90) : "normal"
            tip: sensors.gpu ? "VRAM  " + sensors.gpu.vramUsedMiB + " / " + sensors.gpu.vramTotalMiB + " MiB" : "GPU  n/a"
        }
        Divider {}
        StatusIcons { screen: bar.screen }
        Divider {}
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
