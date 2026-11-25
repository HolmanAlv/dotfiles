// lock/shell.qml: Akira lock screen. Own Quickshell process (run by ~/.local/bin/akira-lock), not the bar's.
// "akira" is imported as a module: akira-lock puts ~/.config/quickshell on QML_IMPORT_PATH
// (a "../akira" directory import does not resolve outside the config root).
import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Pam
import QtQuick
import akira

ShellRoot {
    id: root
    property string text: ""          // shared by every screen's input
    property int failures: 0
    property var kb: ({ caps: false, layout: "?" })
    readonly property bool busy: pam.active
    function refreshKb() { kbProc.running = true }

    readonly property var devs: Networking.devices.values
    readonly property bool eth: devs.some(d => d.type === DeviceType.Wired && d.connected)
    readonly property bool wlan: devs.some(d => d.type === DeviceType.Wifi && d.networks.values.some(n => n.connected))

    Process {
        id: kbProc
        command: ["hyprctl", "devices", "-j"]
        running: true
        stdout: StdioCollector { onStreamFinished: root.kb = Logic.kbInfo(text) }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "activelayout") kbProc.running = true }
    }

    signal failed
    function submit() {
        if (root.text === "" || pam.active) return   // empty Enter never reaches PAM (faillock counts failures)
        pam.start()
    }

    PamContext {
        id: pam
        config: "hyprlock"   // same PAM service as hyprlock: auth include login
        onPamMessage: if (responseRequired) respond(root.text)
        onCompleted: result => {
            if (result === PamResult.Success) {
                lock.locked = false
                quit.start()   // don't rely on lockStateChanged: a lingering process would make `pidof -x akira-lock` skip the next lock
            } else {
                root.failures++
                root.failed()
            }
            root.text = ""
        }
        onError: { root.failures++; root.failed(); root.text = "" }
    }

    // Quit once unlocked, and also when the compositor refuses the lock (another locker already holds it).
    Timer { id: quit; interval: 100; onTriggered: Qt.quit() }

    WlSessionLock {
        id: lock
        locked: true
        onLockStateChanged: if (!locked) quit.start()

        LockSurface { ctx: root }
    }
}
