//@ pragma UseQApplication
// (needed for tray right-click menus: they are Qt platform menus)
// shell.qml: top bar + bottom dock, one per real screen.
import Quickshell
import QtQuick
import "akira"

ShellRoot {
    Launcher {}
    PowerMenu {}
    Switcher {}
    NotificationCenter { id: notifCenter }
    NotificationPopups { center: notifCenter }
    Variants {
        // No bar/dock on the Sunshine virtual screens (tablet, third screen).
        model: Quickshell.screens.filter(s => !s.name.startsWith("Virtual-"))
        delegate: Component {
            Scope {
                required property var modelData
                Bar { screen: modelData; notifs: notifCenter }
                Dock { screen: modelData }
            }
        }
    }
}
