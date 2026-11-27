import Quickshell
import Quickshell.Bluetooth
import QtQuick
import "../akira"

// Bluetooth popup like KDE's: adapter switch, paired devices with type and battery; SCAN lists new ones.
// A selected row shows CONNECT / DISCONNECT / FORGET, or PAIR for a new device.
StatusMenu {
    id: menu
    readonly property var ad: Bluetooth.defaultAdapter
    property var sel: null
    readonly property var devs: ad ? ad.devices.values.filter(d => d.paired || (ad.discovering && d.deviceName !== ""))
        .sort((a, b) => b.connected - a.connected || b.paired - a.paired) : []
    readonly property int maxRows: 9

    tab: "BLUETOOTH // 青歯"
    tabRight: ad && ad.enabled ? devs.filter(d => d.connected).length + " LINKED" : "OFF"
    implicitWidth: 380
    // Fixed size like KDE's applets: a popup that changes height while shown vanishes (Quickshell/KWin).
    bodyHeight: maxRows * 34 + 20

    Component.onDestruction: if (ad && ad.discovering) ad.discovering = false

    function kind(d) { return (d.icon || "").split("-").pop().toUpperCase() }   // input-keyboard -> KEYBOARD

    Row {
        x: 16; y: 32; spacing: 8
        MenuBtn {
            label: menu.ad && menu.ad.enabled ? "ADAPTER: ON" : "ADAPTER: OFF"
            on: !!menu.ad && menu.ad.enabled
            onClicked: if (menu.ad) menu.ad.enabled = !menu.ad.enabled
        }
        MenuBtn {
            visible: !!menu.ad && menu.ad.enabled
            label: menu.ad && menu.ad.discovering ? "SCANNING" : "SCAN"
            on: !!menu.ad && menu.ad.discovering
            onClicked: menu.ad.discovering = !menu.ad.discovering
        }
        MenuBtn { label: "CONFIGURE"; onClicked: { Quickshell.execDetached(["systemsettings", "kcm_bluetooth"]); menu.visible = false } }
    }
    Text {
        visible: !menu.ad || !menu.ad.enabled || menu.devs.length === 0
        x: 16; y: 72
        text: !menu.ad ? "NO ADAPTER" : !menu.ad.enabled ? "BLUETOOTH IS OFF" : "NO PAIRED DEVICES"
        color: Theme.dim; font.family: Theme.display; font.pixelSize: 12; font.letterSpacing: 2
    }
    ListView {
        id: list
        visible: !!menu.ad && menu.ad.enabled
        x: 16; y: 66; width: parent.width - 32
        height: menu.maxRows * 34
        clip: true; spacing: 4; boundsBehavior: Flickable.StopAtBounds
        model: menu.devs
        delegate: Column {
            id: row
            required property var modelData
            readonly property var d: modelData
            readonly property bool open: menu.sel === d
            width: list.width; spacing: 4
            MenuRow {
                icon: "bt"
                label: row.d.name || row.d.deviceName
                info: (row.d.batteryAvailable ? Math.round(row.d.battery * 100) + "%  " : "")
                    + (row.d.pairing ? "PAIRING" : row.d.state === BluetoothDeviceState.Connecting ? "..."
                       : row.d.connected ? "LINKED" : !row.d.paired ? "NEW" : menu.kind(row.d))
                active: row.d.connected || row.open
                onClicked: menu.sel = row.open ? null : row.d
            }
            Row {
                visible: row.open
                x: 32; spacing: 6; height: visible ? 24 : 0
                MenuBtn { visible: row.d.paired && !row.d.connected; label: "CONNECT"; onClicked: row.d.connect() }
                MenuBtn { visible: row.d.connected; label: "DISCONNECT"; onClicked: row.d.disconnect() }
                MenuBtn { visible: !row.d.paired; label: row.d.pairing ? "CANCEL" : "PAIR"
                          onClicked: row.d.pairing ? row.d.cancelPair() : (row.d.trusted = true, row.d.pair()) }
                MenuBtn { visible: row.d.paired; label: "FORGET"; onClicked: { row.d.forget(); menu.sel = null } }
            }
        }
    }
}
