import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts

PanelWindow {
    id: bar
    anchors { top: true; left: true; right: true }
    implicitHeight: 30
    color: "#101014"

    readonly property color fg: "#d8d8dc"
    readonly property color dim: "#6c6c74"
    readonly property color accent: "#e0262b"
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [bar.sink] }

    // Left: workspaces 1-4 (brighter = has windows, red = focused)
    Row {
        anchors { left: parent.left; leftMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater {
            model: 4
            delegate: Rectangle {
                required property int index
                readonly property int wsId: index + 1
                readonly property var ws: Hyprland.workspaces.values.find(w => w.id === wsId)
                readonly property bool focused: Hyprland.focusedWorkspace && Hyprland.focusedWorkspace.id === wsId
                width: 26; height: 20; radius: 3
                color: focused ? bar.accent : "transparent"
                Text {
                    anchors.centerIn: parent
                    text: parent.wsId
                    color: parent.focused ? "#ffffff" : (parent.ws && parent.ws.toplevels.values.length ? bar.fg : bar.dim)
                    font.bold: parent.focused
                }
                MouseArea {
                    anchors.fill: parent
                    onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = ${parent.wsId} })`)
                }
            }
        }
    }

    // Center: clock
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Text {
        anchors.centerIn: parent
        text: Qt.formatDateTime(clock.date, "ddd dd MMM   HH:mm")
        color: bar.fg
    }

    // Right: tray, volume, power profile
    RowLayout {
        anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
        spacing: 14

        Row {
            spacing: 8
            Repeater {
                model: SystemTray.items
                delegate: IconImage {
                    id: trayIcon
                    required property var modelData
                    implicitSize: 18
                    source: modelData.icon
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        onClicked: mouse => {
                            const item = trayIcon.modelData
                            if (mouse.button === Qt.MiddleButton) item.secondaryActivate()
                            else if (mouse.button === Qt.RightButton || item.onlyMenu) {
                                if (item.hasMenu) {
                                    const p = trayIcon.mapToItem(null, 0, bar.height)
                                    item.display(bar, p.x, p.y)
                                }
                            } else item.activate()
                        }
                        onWheel: wheel => trayIcon.modelData.scroll(wheel.angleDelta.y, false)
                    }
                }
            }
        }

        // Volume: scroll = ±5 %, click = mute
        Text {
            readonly property var audio: bar.sink && bar.sink.audio
            text: !audio ? "VOL --" : (audio.muted ? "VOL muted" : `VOL ${Math.round(audio.volume * 100)}%`)
            color: audio && audio.muted ? bar.dim : bar.fg
            MouseArea {
                anchors.fill: parent
                onClicked: if (parent.audio) parent.audio.muted = !parent.audio.muted
                onWheel: wheel => {
                    const a = parent.audio
                    if (a) a.volume = Math.max(0, Math.min(1, a.volume + (wheel.angleDelta.y > 0 ? 0.05 : -0.05)))
                }
            }
        }

        // Power profile: click cycles saver -> balanced -> performance (same as Super+B)
        Text {
            readonly property var names: ["SAVER", "BALANCED", "PERF"]
            text: names[PowerProfiles.profile]
            color: PowerProfiles.profile === PowerProfile.Performance ? bar.accent : bar.fg
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    const max = PowerProfiles.hasPerformanceProfile ? 3 : 2
                    PowerProfiles.profile = (PowerProfiles.profile + 1) % max
                }
            }
        }
    }
}
