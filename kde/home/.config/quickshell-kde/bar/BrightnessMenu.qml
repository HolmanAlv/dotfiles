import Quickshell
import Quickshell.Io
import QtQuick
import "../akira"

// Brightness & Night Light popup, through the same D-Bus services KDE's applet uses
// (org.kde.ScreenBrightness, KWin NightLight). `inhibitor` is a Process owned by the bar that holds a
// Night Light inhibit while it runs (KWin drops the inhibit when its D-Bus caller exits).
StatusMenu {
    id: menu
    property var inhibitor
    property var displays: []      // [{id, label, value, max}]
    property var nl: ({})          // {enabled, running, inhibited, daylight, temp}

    tab: "DISPLAY // 輝度"
    tabRight: nl.enabled ? (nl.inhibited ? "NIGHT LIGHT OFF" : nl.temp + "K") : ""
    implicitWidth: 360
    bodyHeight: 72 + displays.length * 50

    readonly property string q: "qdbus6 org.kde.ScreenBrightness "
    Process {
        running: true
        command: ["sh", "-c", "for d in $(" + menu.q + "/org/kde/ScreenBrightness org.kde.ScreenBrightness.DisplaysDBusNames); do "
            + "o=\"/org/kde/ScreenBrightness/$d org.kde.ScreenBrightness.Display\"; "
            + "echo \"$d|$(" + menu.q + "$o.Label)|$(" + menu.q + "$o.Brightness)|$(" + menu.q + "$o.MaxBrightness)\"; done"]
        stdout: StdioCollector { onStreamFinished: menu.displays = text.trim().split("\n").filter(l => l).map(l => {
            const f = l.split("|"); return { id: f[0], label: f[1], value: +f[2], max: +f[3] || 100 } }) }
    }
    Process {
        id: nlRead
        running: true
        command: ["sh", "-c", "for k in enabled running inhibited daylight currentTemperature; do "
            + "printf '%s ' \"$(qdbus6 org.kde.KWin /org/kde/KWin/NightLight org.kde.KWin.NightLight.$k)\"; done"]
        stdout: StdioCollector { onStreamFinished: {
            const f = text.trim().split(" ")
            menu.nl = { enabled: f[0] === "true", running: f[1] === "true", inhibited: f[2] === "true", daylight: f[3] === "true", temp: +f[4] }
        } }
    }
    Timer { id: nlRefresh; interval: 600; onTriggered: nlRead.running = true }

    // DDC/CI is slow: send the last slider value at most every 200 ms.
    property var pending: null
    Timer { id: push; interval: 200; onTriggered: if (menu.pending) {
        Quickshell.execDetached(["qdbus6", "org.kde.ScreenBrightness", "/org/kde/ScreenBrightness/" + menu.pending.id,
            "org.kde.ScreenBrightness.Display.SetBrightness", String(menu.pending.v), "0"])
        menu.pending = null
    } }

    Column {
        x: 16; y: 32; width: parent.width - 32; spacing: 4
        MenuHead { text: "BRIGHTNESS" }
        Repeater {
            model: menu.displays
            delegate: Column {
                id: disp
                required property var modelData
                property real value: modelData.value / modelData.max
                width: parent.width; spacing: 2
                Text { width: parent.width; text: disp.modelData.label; elide: Text.ElideRight
                       color: "#c9ccd5"; font.family: Theme.display; font.pixelSize: 12; height: 18 }
                MenuSlider {
                    icon: "sun"; value: disp.value
                    onMoved: v => { disp.value = v; menu.pending = { id: disp.modelData.id, v: Math.round(v * disp.modelData.max) }; if (!push.running) push.start() }
                }
            }
        }
        Item { width: 1; height: 6 }
        MenuHead { text: "NIGHT LIGHT" }
        Item {
            width: parent.width; height: 30
            Icon { id: bulb; x: 8; anchors.verticalCenter: parent.verticalCenter; name: "bulb"; size: 14
                   color: menu.nl.running && !menu.nl.inhibited ? Theme.red : Theme.dim }
            Text {
                anchors { left: bulb.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                text: !menu.nl.enabled ? "OFF" : menu.nl.inhibited ? "SUSPENDED"
                    : (menu.nl.daylight ? "DAY  " : "NIGHT  ") + menu.nl.temp + "K"
                color: Theme.fg; font.family: Theme.display; font.pixelSize: 13; font.letterSpacing: 1
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                MenuBtn {
                    visible: !!menu.nl.enabled
                    label: menu.inhibitor && menu.inhibitor.running ? "RESUME" : "SUSPEND"
                    on: !!menu.inhibitor && menu.inhibitor.running
                    onClicked: { menu.inhibitor.running = !menu.inhibitor.running; nlRefresh.restart() }
                }
                MenuBtn { label: "CONFIGURE"; onClicked: { Quickshell.execDetached(["systemsettings", "kcm_nightlight"]); menu.visible = false } }
            }
        }
    }
}
