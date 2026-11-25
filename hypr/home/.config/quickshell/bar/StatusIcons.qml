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

    component Cell: Item {
        id: cell
        property string icon
        property color color: Theme.fg
        property bool off: false
        signal clicked
        signal middleClicked
        signal wheeled(int dy)
        width: 26; height: Theme.barHeight
        Icon { anchors.centerIn: parent; name: cell.icon; size: 16; color: cell.off ? Theme.dim : cell.color }
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            onClicked: m => m.button === Qt.MiddleButton ? cell.middleClicked() : cell.clicked()
            onWheel: wheel => cell.wheeled(wheel.angleDelta.y)
        }
    }

    Cell {
        icon: root.wired ? "ethernet" : Logic.wifiIcon(!!root.net, root.net ? root.net.signalStrength : 0)
        off: !root.wired && !root.net
        onClicked: wifiMenu.toggle()
        WifiMenu { id: wifiMenu; target: parent; screen: root.screen; dev: root.wifiDev }
    }
    Cell {
        icon: root.bt && root.bt.enabled ? "bt" : "bt-off"
        off: !(root.bt && root.bt.enabled)
        onClicked: btMenu.toggle()
        BluetoothMenu { id: btMenu; target: parent; screen: root.screen }
    }
    Cell {
        icon: root.sinkAudio && root.sinkAudio.muted ? "vol-mute" : "vol"
        off: !root.sinkAudio || root.sinkAudio.muted
        onClicked: audioMenu.toggle()
        AudioMenu { id: audioMenu; target: parent; screen: root.screen }
        onMiddleClicked: if (root.sinkAudio) root.sinkAudio.muted = !root.sinkAudio.muted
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
