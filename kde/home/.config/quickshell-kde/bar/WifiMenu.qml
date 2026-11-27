import Quickshell
import Quickshell.Networking
import QtQuick
import "../akira"

StatusMenu {
    id: menu
    property var dev
    readonly property var cur: dev ? dev.networks.values.find(n => n.connected) : null
    readonly property var nets: dev ? dev.networks.values.filter(n => n.name !== "")
        .sort((a, b) => b.connected - a.connected || b.signalStrength - a.signalStrength) : []
    tab: "WI-FI // 無線"
    tabRight: Networking.wifiEnabled ? (cur ? cur.name : "NO LINK") : "OFF"
    bodyHeight: Networking.wifiEnabled ? Math.min(8, Math.max(1, nets.length)) * 34 + 20 + (nets.length > 8 ? 18 : 0) : 38

    // Scan only while the menu is open.
    // The menu is destroyed on close, which leaves the property at its last value: switch the scanner off explicitly.
    Component.onDestruction: if (dev) dev.scannerEnabled = false
    Binding { target: menu.dev; property: "scannerEnabled"; value: menu.visible && Networking.wifiEnabled; when: !!menu.dev }

    // Turning the radio off needs a second click within 3 s (remote sessions ride on Wi-Fi); on is one click.
    property bool armed: false
    Timer { id: disarm; interval: 3000; onTriggered: menu.armed = false }
    MenuBtn {
        x: 16; y: 32
        label: !Networking.wifiEnabled ? "RADIO: OFF" : menu.armed ? "CONFIRM OFF" : "RADIO: ON"
        on: Networking.wifiEnabled
        onClicked: {
            if (!Networking.wifiEnabled) Networking.wifiEnabled = true
            else if (!menu.armed) { menu.armed = true; disarm.restart() }
            else { menu.armed = false; disarm.stop(); Networking.wifiEnabled = false }
        }
    }
    Text {
        visible: !Networking.wifiEnabled || nets.length === 0
        x: 16; y: 74
        text: Networking.wifiEnabled ? "SCANNING..." : "WI-FI IS OFF"
        color: Theme.dim; font.family: Theme.display; font.pixelSize: 12; font.letterSpacing: 2
    }
    Column {
        visible: Networking.wifiEnabled
        x: 16; y: 66; width: parent.width - 32; spacing: 4
        Repeater {
            model: menu.nets.slice(0, 8)
            delegate: MenuRow {
                required property var modelData
                icon: Logic.wifiIcon(true, modelData.signalStrength)
                label: modelData.name
                info: modelData.connected ? "LINKED" : modelData.known ? "SAVED" : ""
                extraIcon: modelData.security === WifiSecurityType.Open || modelData.security === WifiSecurityType.Owe ? "" : "lock"
                active: modelData.connected
                onClicked: {
                    if (modelData.connected) return                 // never disconnect from here
                    if (modelData.known || extraIcon === "") modelData.connect()
                    else Quickshell.execDetached(["nm-connection-editor"])  // no password entry in this plan
                    menu.visible = false
                }
            }
        }
        Text { visible: menu.nets.length > 8; text: "+" + (menu.nets.length - 8) + " MORE"; height: 14
               color: Theme.dim; font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 2 }
    }
}
