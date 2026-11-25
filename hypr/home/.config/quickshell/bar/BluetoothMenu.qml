import Quickshell
import Quickshell.Bluetooth
import QtQuick
import "../akira"

StatusMenu {
    id: menu
    readonly property var ad: Bluetooth.defaultAdapter
    readonly property var devs: ad ? ad.devices.values.filter(d => d.paired)
        .sort((a, b) => b.connected - a.connected) : []
    tab: "BLUETOOTH // 青歯"
    tabRight: ad && ad.enabled ? devs.filter(d => d.connected).length + " LINKED" : "OFF"
    bodyHeight: ad && ad.enabled ? Math.min(8, Math.max(1, devs.length)) * 34 + 20 + (devs.length > 8 ? 18 : 0) : 38

    Row {
        x: 16; y: 32; spacing: 8
        MenuBtn {
            label: menu.ad && menu.ad.enabled ? "ADAPTER: ON" : "ADAPTER: OFF"
            on: !!menu.ad && menu.ad.enabled
            onClicked: if (menu.ad) menu.ad.enabled = !menu.ad.enabled
        }
        MenuBtn { label: "MANAGE"; onClicked: { Quickshell.execDetached(["blueman-manager"]); menu.visible = false } }
    }
    Text {
        visible: !menu.ad || !menu.ad.enabled || menu.devs.length === 0
        x: 16; y: 74
        text: !menu.ad ? "NO ADAPTER" : !menu.ad.enabled ? "BLUETOOTH IS OFF" : "NO PAIRED DEVICES"
        color: Theme.dim; font.family: Theme.display; font.pixelSize: 12; font.letterSpacing: 2
    }
    Column {
        visible: !!menu.ad && menu.ad.enabled
        x: 16; y: 66; width: parent.width - 32; spacing: 4
        Repeater {
            model: menu.devs.slice(0, 8)
            delegate: MenuRow {
                required property var modelData
                icon: "bt"
                label: modelData.name
                info: (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%  " : "")
                       + (modelData.connected ? "LINKED" : "")
                active: modelData.connected
                onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
            }
        }
        Text { visible: menu.devs.length > 8; text: "+" + (menu.devs.length - 8) + " MORE"; height: 14
               color: Theme.dim; font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 2 }
    }
}
