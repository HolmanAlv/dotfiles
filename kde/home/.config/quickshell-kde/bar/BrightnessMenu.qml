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
    tabRight: nl.enabled && !nl.inhibited && !nl.daylight ? "FILTER " + nl.temp + "K" : ""
    implicitWidth: 360
    // Fixed height (room for 2 displays): the list arrives after the popup is shown, and a resize while shown hides it.
    bodyHeight: 76 + 2 * 50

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
    // Live state: re-read on every NightLight property change (inhibit, transitions, schedule).
    Process {
        running: true
        command: ["dbus-monitor", "--session", "type='signal',path='/org/kde/KWin/NightLight',member='PropertiesChanged'"]
        stdout: SplitParser { onRead: l => { if (l.indexOf("PropertiesChanged") >= 0) nlRefresh.restart() } }
    }
    Timer { id: nlRefresh; interval: 150; onTriggered: nlRead.running = true }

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
            // The warm color filter: ON (night, warm), PAUSED (held off from here), DAYTIME (no filter now), DISABLED (in Settings)
            readonly property string st: !menu.nl.enabled ? "DISABLED" : menu.nl.inhibited ? "PAUSED" : menu.nl.daylight ? "DAYTIME" : "ON"
            id: nlRow
            width: parent.width; height: 30
            Icon { id: bulb; x: 8; anchors.verticalCenter: parent.verticalCenter; name: "bulb"; size: 14
                   color: nlRow.st === "ON" ? Theme.red : Theme.dim }
            Column {
                anchors { left: bulb.right; leftMargin: 12; verticalCenter: parent.verticalCenter }
                Text { text: "FILTER " + nlRow.st; color: Theme.fg; font.family: Theme.display; font.pixelSize: 13; font.letterSpacing: 1 }
                Text { text: nlRow.st === "DISABLED" ? "TURN IT ON IN SETTINGS" : "SCREEN AT " + menu.nl.temp + "K"
                       color: Theme.dim; font.family: Theme.display; font.pixelSize: 10; font.letterSpacing: 1 }
            }
            Row {
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 6
                MenuBtn {
                    // Acts on what KWin reports; RESUME also restarts a holder that lost its inhibit.
                    visible: nlRow.st !== "DISABLED"
                    label: menu.nl.inhibited ? "RESUME" : "PAUSE"
                    on: !!menu.nl.inhibited
                    onClicked: {
                        const wantPause = !menu.nl.inhibited
                        menu.nl = Object.assign({}, menu.nl, { inhibited: wantPause })   // instant feedback; KWin's read confirms
                        menu.inhibitor.running = false
                        if (wantPause) Qt.callLater(() => menu.inhibitor.running = true)
                    }
                }
                MenuBtn { label: "CONFIGURE"; onClicked: { Quickshell.execDetached(["systemsettings", "kcm_nightlight"]); menu.visible = false } }
            }
        }
    }
}
