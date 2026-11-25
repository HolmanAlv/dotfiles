import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import QtQuick
import "../akira"

Row {
    id: root
    required property var notifs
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

    // Menus exist only while open. The 250 ms guard stops the click that closed the grab from reopening it.
    function toggle(l) {
        if (!l.active && Date.now() - l.closedAt > 250) l.active = true
    }

    component Cell: Item {
        id: cell
        property string icon
        property color color: Theme.fg
        property bool off: false
        signal clicked
        signal wheeled(int dy)
        width: 26; height: Theme.barHeight
        Icon { anchors.centerIn: parent; name: cell.icon; size: 16; color: cell.off ? Theme.dim : cell.color }
        MouseArea {
            anchors.fill: parent
            onClicked: cell.clicked()
            onWheel: wheel => cell.wheeled(wheel.angleDelta.y)
        }
    }

    Cell {
        icon: root.wired ? "ethernet" : Logic.wifiIcon(!!root.net, root.net ? root.net.signalStrength : 0)
        off: !root.wired && !root.net
        id: wifiCell
        onClicked: root.toggle(wifiLoader)
        LazyLoader {
            id: wifiLoader
            property double closedAt: 0
            WifiMenu { target: wifiCell; screen: root.screen; dev: root.wifiDev; onDismissed: { wifiLoader.closedAt = Date.now(); wifiLoader.active = false } }
        }
    }
    Cell {
        icon: root.bt && root.bt.enabled ? "bt" : "bt-off"
        off: !(root.bt && root.bt.enabled)
        id: btCell
        onClicked: root.toggle(btLoader)
        LazyLoader {
            id: btLoader
            property double closedAt: 0
            BluetoothMenu { target: btCell; screen: root.screen; onDismissed: { btLoader.closedAt = Date.now(); btLoader.active = false } }
        }
    }
    Cell {
        icon: root.sinkAudio && root.sinkAudio.muted ? "vol-mute" : "vol"
        off: !root.sinkAudio || root.sinkAudio.muted
        id: audioCell
        onClicked: root.toggle(audioLoader)
        LazyLoader {
            id: audioLoader
            property double closedAt: 0
            AudioMenu { target: audioCell; screen: root.screen; onDismissed: { audioLoader.closedAt = Date.now(); audioLoader.active = false } }
        }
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
    Cell {
        icon: Logic.profileIcon(PowerProfiles.profile)
        color: PowerProfiles.profile === PowerProfile.PowerSaver ? Theme.teal
             : PowerProfiles.profile === PowerProfile.Performance ? Theme.red : Theme.fg
        // click cycles saver -> balanced -> performance (same as Super+B)
        onClicked: PowerProfiles.profile = (PowerProfiles.profile + 1) % (PowerProfiles.hasPerformanceProfile ? 3 : 2)
    }
    BellIcon { center: root.notifs; screen: root.screen }
}
