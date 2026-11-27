import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Services.Mpris
import QtQuick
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

    // Menus exist only while open. The 250 ms guard stops the click that closed the grab from reopening it.
    // Clicks on the bar do not dismiss the popup (same client), so a second click on the icon closes it.
    function toggle(l) {
        if (l.active) l.active = false
        else if (Date.now() - l.closedAt > 250) l.active = true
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
        readonly property var st: Logic.netIcon({ wired: !!root.wired, wifiOn: Networking.wifiEnabled, connected: !!root.net,
            strength: root.net ? root.net.signalStrength : 0,
            limited: Networking.connectivity !== NetworkConnectivity.Full && Networking.connectivity !== NetworkConnectivity.Unknown })
        icon: st.icon; ghost: st.ghost; badge: st.alert ? "alert" : ""; off: st.off
        onClicked: Plasma.toggle(Plasma.network)
    }
    Cell {
        icon: root.bt && root.bt.enabled ? "bt" : "bt-off"
        off: !(root.bt && root.bt.enabled)
        onClicked: Plasma.toggle(Plasma.bluetooth)
    }
    Cell {
        icon: "sun"
        onClicked: Plasma.toggle(Plasma.brightness)
    }
    Cell {   // only while something plays or is paused
        visible: Mpris.players.values.length > 0
        icon: "media"
        onClicked: Plasma.toggle(Plasma.media)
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
        // click cycles saver -> balanced -> performance (same as Super+B)
        onClicked: PowerProfiles.profile = (PowerProfiles.profile + 1) % (PowerProfiles.hasPerformanceProfile ? 3 : 2)
    }
}
