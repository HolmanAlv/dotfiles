import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import "../akira"

StatusMenu {
    id: menu
    readonly property var audioNodes: Pipewire.nodes.values.filter(n => !n.isStream && n.audio)
    readonly property var sinks: audioNodes.filter(n => n.isSink)
    readonly property var sources: audioNodes.filter(n => !n.isSink)
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource
    PwObjectTracker { objects: menu.audioNodes }

    tab: "AUDIO // 音声"
    tabRight: sink ? Math.round(sink.audio.volume * 100) + "%" : ""
    // header + slider + rows + header + slider, fixed for 4 outputs and 3 inputs: a device that comes or goes
    // (a Bluetooth headset) must not resize the popup while shown, or it vanishes (KWin).
    bodyHeight: 14 + 16 + 30 + 4 * 34 + 16 + 30 + 3 * 34

    component Head: Text {
        color: Theme.dim; font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 2
        height: 16
    }

    Column {
        x: 16; y: 30; width: parent.width - 32; spacing: 4
        Head { text: "OUTPUT" }
        Repeater {
            model: menu.sinks
            delegate: MenuRow {
                required property var modelData
                icon: "vol"
                label: modelData.nickname || modelData.description || modelData.name
                info: modelData === menu.sink ? "DEFAULT" : ""
                active: modelData === menu.sink
                onClicked: Pipewire.preferredDefaultAudioSink = modelData
            }
        }
        MenuSlider {
            icon: menu.sink && menu.sink.audio.muted ? "vol-mute" : "vol"
            onMuteClicked: if (menu.sink) menu.sink.audio.muted = !menu.sink.audio.muted
            visible: !!menu.sink
            value: menu.sink ? menu.sink.audio.volume : 0
            muted: !!menu.sink && menu.sink.audio.muted
            onMoved: v => { if (menu.sink) menu.sink.audio.volume = v }
        }
        Head { text: "INPUT" }
        Repeater {
            model: menu.sources
            delegate: MenuRow {
                required property var modelData
                icon: "mic"
                label: modelData.nickname || modelData.description || modelData.name
                info: modelData === menu.source ? "DEFAULT" : ""
                active: modelData === menu.source
                onClicked: Pipewire.preferredDefaultAudioSource = modelData
            }
        }
        MenuSlider {
            icon: menu.source && menu.source.audio.muted ? "mic-mute" : "mic"
            onMuteClicked: if (menu.source) menu.source.audio.muted = !menu.source.audio.muted
            visible: !!menu.source
            value: menu.source ? menu.source.audio.volume : 0
            muted: !!menu.source && menu.source.audio.muted
            onMoved: v => { if (menu.source) menu.source.audio.volume = v }
        }
    }
}
