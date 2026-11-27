import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import Quickshell.Io
import QtQuick
import QtQuick.Shapes
import "../akira"

Row {
    id: root
    property var screen
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: [root.sink, root.source] }

    readonly property var devs: Networking.devices.values
    readonly property var wired: devs.find(d => d.type === DeviceType.Wired && d.connected)
    readonly property var wifiDev: devs.find(d => d.type === DeviceType.Wifi)
    readonly property var net: wifiDev ? wifiDev.networks.values.find(n => n.connected) : null
    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var sinkAudio: sink && sink.audio
    readonly property var srcAudio: source && source.audio

    readonly property var bat: UPower.displayDevice
    Drives { id: removables }

    // Open/close a popup by name (Bar's IpcHandler: `qs -p ~/.config/quickshell-kde ipc call bar popup wifi`).
    function popup(name) {
        const l = { wifi: wifiPop, bluetooth: btPop, brightness: sunPop, media: mediaPop, audio: audioPop,
                    devices: drivesPop, battery: batPop }[name]
        if (l) l.toggle()
    }

    component Cell: Item {
        id: cell
        property string icon
        property color color: Theme.fg
        property bool off: false
        property string ghost: ""   // full-strength outline drawn dim underneath (wifi: bars not reached)
        property string badge: ""   // small mark drawn over the icon (wifi: no full internet)
        signal clicked
        signal wheeled(int dy)
        width: 26; height: Theme.barHeight
        Icon { anchors.centerIn: parent; visible: cell.ghost !== ""; name: cell.ghost; size: 16; color: Theme.dim; opacity: 0.45 }
        Icon { anchors.centerIn: parent; name: cell.icon; size: 16; color: cell.off ? Theme.dim : cell.color }
        Icon { anchors.centerIn: parent; visible: cell.badge !== ""; name: cell.badge; size: 16; color: cell.color }
        MouseArea {
            anchors.fill: parent
            onClicked: cell.clicked()
            onWheel: wheel => cell.wheeled(wheel.angleDelta.y)
        }
    }

    Cell {
        id: wifiCell
        readonly property var st: Logic.netIcon({ wired: !!root.wired, wifiOn: Networking.wifiEnabled, connected: !!root.net,
            strength: root.net ? root.net.signalStrength : 0,
            limited: Networking.connectivity !== NetworkConnectivity.Full && Networking.connectivity !== NetworkConnectivity.Unknown })
        icon: st.icon; ghost: st.ghost; badge: st.alert ? "alert" : ""; off: st.off
        onClicked: wifiPop.toggle()
        PopupLoader { id: wifiPop; WifiMenu { target: wifiCell; dev: root.wifiDev; onDismissed: wifiPop.close() } }
    }
    Cell {
        id: btCell
        icon: root.bt && root.bt.enabled ? "bt" : "bt-off"
        off: !(root.bt && root.bt.enabled)
        onClicked: btPop.toggle()
        PopupLoader { id: btPop; BluetoothMenu { target: btCell; onDismissed: btPop.close() } }
    }
    Cell {
        id: sunCell
        icon: "sun"
        onClicked: sunPop.toggle()
        PopupLoader { id: sunPop; BrightnessMenu { target: sunCell; inhibitor: nightLightOff; onDismissed: sunPop.close() } }
        // Holds a KWin Night Light inhibit while running ("SUSPEND"); outlives the popup.
        Process {
            id: nightLightOff
            // `bus` must stay referenced: if Python frees the connection, KWin sees the caller leave and uninhibits.
            command: ["python3", "-c", "import gi\nfrom gi.repository import Gio, GLib\nbus = Gio.bus_get_sync(Gio.BusType.SESSION)\n"
                + "bus.call_sync('org.kde.KWin', '/org/kde/KWin/NightLight', "
                + "'org.kde.KWin.NightLight', 'inhibit', None, None, 0, -1, None)\nGLib.MainLoop().run()"]
        }
    }
    Cell {   // only while something plays or is paused
        id: mediaCell
        visible: Mpris.players.values.length > 0
        icon: "media"
        onClicked: mediaPop.toggle()
        PopupLoader { id: mediaPop; MediaMenu { target: mediaCell; onDismissed: mediaPop.close() } }
    }
    Cell {
        id: audioCell
        icon: root.sinkAudio && root.sinkAudio.muted ? "vol-mute" : "vol"
        off: !root.sinkAudio || root.sinkAudio.muted
        onClicked: audioPop.toggle()
        PopupLoader { id: audioPop; AudioMenu { target: audioCell; onDismissed: audioPop.close() } }
        onWheeled: dy => {
            const a = root.sinkAudio
            if (a) a.volume = Math.max(0, Math.min(1, a.volume + (dy > 0 ? 0.05 : -0.05)))
        }
    }
    Cell {
        icon: root.srcAudio && root.srcAudio.muted ? "mic-mute" : "mic"
        off: !root.srcAudio || root.srcAudio.muted
        onClicked: if (root.srcAudio) root.srcAudio.muted = !root.srcAudio.muted
    }
    Cell {   // only while a removable drive is plugged in, like KDE's Disks & Devices
        id: drivesCell
        visible: removables.list.length > 0
        icon: "drive"
        onClicked: drivesPop.toggle()
        PopupLoader { id: drivesPop; DevicesMenu { target: drivesCell; drives: removables; onDismissed: drivesPop.close() } }
    }
    Item {   // battery: level fill, bolt while charging, percentage while on battery
        id: batCell
        visible: root.bat.isLaptopBattery
        readonly property real pct: root.bat.percentage
        readonly property bool low: UPower.onBattery && pct <= 0.15
        width: batRow.width + 10; height: Theme.barHeight
        Row {
            id: batRow
            anchors.centerIn: parent; spacing: 5
            Shape {   // vertical cell with a cut top-right corner (Akira), filled from the bottom
                id: cellShape
                readonly property color c: batCell.low ? Theme.red : Theme.fg
                width: 10; height: 16; anchors.verticalCenter: parent.verticalCenter
                ShapePath {
                    strokeColor: cellShape.c; strokeWidth: 1.5; fillColor: "transparent"
                    capStyle: ShapePath.SquareCap; joinStyle: ShapePath.MiterJoin
                    PathSvg { path: "M3 0.75h3M0.75 2.75h6l2.5 2.5v10H0.75z" }
                }
                Rectangle { x: 2.75; width: 4.5; y: 13.25 - height; height: 8.5 * batCell.pct; color: cellShape.c }
                Icon { visible: root.bat.state === UPowerDeviceState.Charging; anchors.centerIn: parent; name: "perf"; size: 10; color: Theme.red }
            }
            Text { visible: UPower.onBattery; anchors.verticalCenter: parent.verticalCenter; text: Math.round(batCell.pct * 100) + "%"
                   color: batCell.low ? Theme.red : Theme.fg; font.family: Theme.mono; font.pixelSize: 11 }
        }
        MouseArea { anchors.fill: parent; onClicked: batPop.toggle() }
        PopupLoader { id: batPop; BatteryMenu { target: batCell; onDismissed: batPop.close() } }
    }
    Cell {
        icon: Logic.profileIcon(PowerProfiles.profile)
        // click cycles saver -> balanced -> performance (same as Super+B)
        onClicked: PowerProfiles.profile = (PowerProfiles.profile + 1) % (PowerProfiles.hasPerformanceProfile ? 3 : 2)
    }
}
