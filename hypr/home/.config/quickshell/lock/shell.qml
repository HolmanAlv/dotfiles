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

    property string pamMsg: ""         // PAM text that needs no answer (e.g. faillock's "account is locked"), shown until the next keystroke
    property bool pamErr: false
    onTextChanged: if (text !== "") { pamMsg = ""; pamErr = false }
    property string pending: ""        // the text PAM gets: a copy, so Escape during PAM can't send ""

    // faillock sends two: "The account is locked due to 3 failed logins." + "(10 minutes left to unlock)"
    function addPamMessage(msg, isError) {
        pamMsg = pamMsg === "" ? msg : pamMsg + " " + msg
        pamErr = pamErr || isError
    }

    signal failed
    function submit() {
        if (root.text === "" || pam.active) return   // empty Enter never reaches PAM (faillock counts failures)
        pending = root.text
        pam.start()
    }

    PamContext {
        id: pam
        config: "hyprlock"   // same PAM service as hyprlock: auth include login
        onPamMessage: {
            if (responseRequired) { respond(root.pending); return }
            root.addPamMessage(message, messageIsError)
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                lock.locked = false
                quit.start()   // don't rely on lockStateChanged: a lingering process would make `pidof -x akira-lock` skip the next lock
            } else {
                root.failures++
                root.failed()
            }
            root.text = ""
            root.pending = ""
        }
        // no onError: PamContext emits completed(PamResult.Error) after error(), which counts the failure once
    }

    // Quit once unlocked, and also when the compositor refuses the lock (another locker already holds it).
    Timer { id: quit; interval: 100; onTriggered: Qt.quit() }

    // akira-lock waits for this marker and falls back to hyprlock without it (a QML load error leaves qs running unlocked).
    Process { id: okMarker; command: ["touch", Quickshell.env("AKIRA_LOCK_OK")] }   // path exported by akira-lock

    WlSessionLock {
        id: lock
        locked: true
        onLockStateChanged: if (!locked) quit.start()
        onSecureStateChanged: if (secure) okMarker.running = true

        LockSurface { ctx: root }
    }
}
