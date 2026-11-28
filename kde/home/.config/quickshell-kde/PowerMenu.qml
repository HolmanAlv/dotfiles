import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import "akira"

// Power menu, replaces Plasma's logout screen (its QML can't be themed since 6.8: it only loads the shell package).
// Toggled with `akira-power` (Ctrl+Alt+Del, Meta+X).
// LOG OUT, REBOOT and SHUT DOWN need a second press within 3 s (label turns to CONFIRM).
Scope {
    id: root
    property bool open: false
    property int sel: 0
    property int armed: -1   // index waiting for its confirming press, -1 = none

    // Log out / reboot / shut down through ksmserver, so Plasma saves the session and closes apps properly.
    readonly property var items: [
        { icon: "lock",     label: "LOCK",     key: Qt.Key_L, cmd: ["loginctl", "lock-session"], confirm: false },
        { icon: "logout",   label: "LOG OUT",  key: Qt.Key_O, cmd: ["qdbus6", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logout"], confirm: true },
        { icon: "suspend",  label: "SUSPEND",  key: Qt.Key_S, cmd: ["systemctl", "suspend"],     confirm: false },
        { icon: "reboot",   label: "REBOOT",   key: Qt.Key_R, cmd: ["qdbus6", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logoutAndReboot"], confirm: true },
        { icon: "shutdown", label: "SHUT DOWN", key: Qt.Key_D, cmd: ["qdbus6", "org.kde.Shutdown", "/Shutdown", "org.kde.Shutdown.logoutAndShutdown"], confirm: true }
    ]

    function run(i) {
        sel = i
        if (items[i].confirm && armed !== i) { armed = i; confirmTimer.restart(); return }
        open = false
        Quickshell.execDetached(items[i].cmd)
    }
    function handle(key, mods) {
        const n = items.length
        if (key === Qt.Key_Escape) open = false
        else if (key === Qt.Key_Right || key === Qt.Key_Down || key === Qt.Key_Tab) sel = (sel + 1) % n
        else if (key === Qt.Key_Left || key === Qt.Key_Up || key === Qt.Key_Backtab) sel = (sel + n - 1) % n
        else if (key === Qt.Key_Return || key === Qt.Key_Enter) run(sel)
        else {
            if (mods & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return false
            const i = items.findIndex(it => it.key === key)
            if (i < 0) return false
            run(i)
        }
        return true
    }
    onSelChanged: armed = -1
    onOpenChanged: { armed = -1; confirmTimer.stop(); if (open) { sel = 0; keys.forceActiveFocus() } }

    Timer { id: confirmTimer; interval: 3000; onTriggered: root.armed = -1 }

    IpcHandler {
        target: "power"
        function toggle(): void { root.open = !root.open }
    }

    PanelWindow {
        screen: Quickshell.screens.find(s => s.name === "HDMI-A-1") ?? Quickshell.screens[0]
        visible: root.open
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: root.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
        WlrLayershell.namespace: "akira-power"
        color: "#99000000"

        MouseArea { anchors.fill: parent; onClicked: root.open = false }

        CutPanel {
            anchors.centerIn: parent
            width: 700; height: 190
            tab: "SYSTEM // 電源"
            brackets: ""
            MouseArea { anchors.fill: parent } // swallow clicks so they do not reach the catcher

            FocusScope {
                id: keys
                anchors.fill: parent
                Keys.onPressed: e => {
                    if (e.isAutoRepeat) { e.accepted = true; return } // a held key must not confirm
                    if (root.handle(e.key, e.modifiers)) e.accepted = true
                }

                Row {
                    anchors { fill: parent; topMargin: 44; leftMargin: 20; rightMargin: 20; bottomMargin: 20 }
                    spacing: 10
                    Repeater {
                        model: root.items
                        delegate: Item {
                            id: btn
                            required property var modelData
                            required property int index
                            readonly property bool on: index === root.sel
                            readonly property bool ask: index === root.armed
                            width: (parent.width - 40) / 5; height: parent.height
                            Rectangle {
                                anchors.fill: parent
                                color: btn.ask ? "#33e0262b" : btn.on ? "#1fe0262b" : "transparent"
                                border.color: Theme.red; border.width: btn.on ? 2 : 1
                                opacity: btn.on ? 1 : 0.7
                            }
                            Icon {
                                name: btn.modelData.icon; size: 40
                                color: Theme.red
                                anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 18 }
                            }
                            Text {
                                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
                                text: btn.ask ? "CONFIRM" : btn.modelData.label
                                color: btn.ask ? Theme.amber : Theme.fg
                                font.family: Theme.display; font.pixelSize: 14; font.letterSpacing: 1
                            }
                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                onPositionChanged: root.sel = btn.index
                                onClicked: root.run(btn.index)
                            }
                        }
                    }
                }
            }
        }
    }
}
