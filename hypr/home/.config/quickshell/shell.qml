//@ pragma UseQApplication
// (needed for tray right-click menus: they are Qt platform menus)
// shell.qml: phase 2 shell = top bar (workspaces, clock, tray, volume, power profile) + bottom dock.
// Minimal styling on purpose: the Akira look comes in phase 4.
import Quickshell
import QtQuick

ShellRoot {
    Variants {
        // No bar/dock on the Sunshine virtual screens (tablet, third screen).
        model: Quickshell.screens.filter(s => !s.name.startsWith("Virtual-"))
        delegate: Component {
            Scope {
                required property var modelData
                Bar { screen: modelData }
                Dock { screen: modelData }
            }
        }
    }
}
