//@ pragma UseQApplication
// (needed for tray right-click menus: they are Qt platform menus)
// Quickshell on KDE Plasma (KWin): Akira top bar + app launcher. Plasma keeps notifications and the dock.
import Quickshell
import QtQuick
import "akira"

ShellRoot {
    Launcher {}
    PowerMenu {}
    Variants {
        // No bar on the Sunshine virtual screens (tablet, third screen).
        model: Quickshell.screens.filter(s => !s.name.startsWith("Virtual-"))
        delegate: Component {
            Bar { required property var modelData; screen: modelData }
        }
    }
}
