import Quickshell
import Quickshell.Networking
import QtQuick
import "../akira"

// Wi-Fi popup like KDE's Networks: radio, search, list; a selected row shows CONNECT (with a password
// field for new secured networks) / DISCONNECT / FORGET.
StatusMenu {
    id: menu
    property var dev
    property string query: ""
    property var sel: null
    property bool askPsk: false
    readonly property var cur: dev ? dev.networks.values.find(n => n.connected) : null
    // Rebuilt only when networks come or go, the link changes or the search changes, never on signal
    // updates (a new list every few seconds would jump the scroll and the selection); frozen while typing a password.
    property var nets: []
    function refresh(force) {
        if (!force && (askPsk || sel || list.contentY > 0)) return   // don't move rows under the user
        nets = dev ? dev.networks.values
            .filter(n => n.name !== "" && n.name.toLowerCase().indexOf(query.toLowerCase()) >= 0)
            .sort((a, b) => b.connected - a.connected || b.known - a.known || b.signalStrength - a.signalStrength) : []
    }
    Component.onCompleted: refresh(true)
    onQueryChanged: refresh(true)
    onCurChanged: refresh(true)
    onAskPskChanged: refresh()
    Connections { target: menu.dev ? menu.dev.networks : null; function onValuesChanged() { menu.refresh() } }
    readonly property int maxRows: 9

    tab: "WI-FI // 無線"
    tabRight: Networking.wifiEnabled ? (cur ? cur.name.toUpperCase() : "NO LINK") : "OFF"
    implicitWidth: 380
    // Fixed size like KDE's applets: a popup that changes height while shown vanishes (Quickshell/KWin).
    bodyHeight: maxRows * 34 + 20

    // Scan only while open; the menu is destroyed on close, so switch the scanner off explicitly.
    Component.onDestruction: if (dev) dev.scannerEnabled = false
    Binding { target: menu.dev; property: "scannerEnabled"; value: menu.visible && Networking.wifiEnabled; when: !!menu.dev }

    function secured(n) { return n.security !== WifiSecurityType.Open && n.security !== WifiSecurityType.Owe }
    function select(n) { sel = sel === n ? null : n; askPsk = false; armed = "" }

    // Radio off and disconnect need a second click on the same button within 3 s (remote sessions ride on Wi-Fi).
    property string armed: ""   // "radio", "disc" or ""
    Timer { id: disarm; interval: 3000; onTriggered: menu.armed = "" }
    function confirm(kind, fn) {
        if (armed !== kind) { armed = kind; disarm.restart(); return }
        armed = ""; disarm.stop(); fn()
    }

    Row {
        x: 16; y: 32; spacing: 8
        MenuBtn {
            label: !Networking.wifiEnabled ? "RADIO: OFF" : menu.armed === "radio" ? "CONFIRM OFF" : "RADIO: ON"
            on: Networking.wifiEnabled
            onClicked: Networking.wifiEnabled ? menu.confirm("radio", () => Networking.wifiEnabled = false) : Networking.wifiEnabled = true
        }
        Rectangle {
            visible: Networking.wifiEnabled
            width: 150; height: 24; color: "#0a0b10"; border { width: 1; color: search.activeFocus ? Theme.red : Theme.line2 }
            Icon { id: mag; x: 6; anchors.verticalCenter: parent.verticalCenter; name: "search"; size: 12; color: Theme.dim }
            TextInput {
                id: search
                anchors { left: mag.right; leftMargin: 6; right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                color: Theme.fg; font.family: Theme.display; font.pixelSize: 12; clip: true
                onTextChanged: menu.query = text
                Text { visible: !parent.text; text: "SEARCH"; color: Theme.dim; font: parent.font }
            }
        }
        MenuBtn { label: "CONFIGURE"; onClicked: { Quickshell.execDetached(["systemsettings", "kcm_networkmanagement"]); menu.visible = false } }
    }
    Text {
        visible: !Networking.wifiEnabled || menu.nets.length === 0
        x: 16; y: 72
        text: !Networking.wifiEnabled ? "WI-FI IS OFF" : menu.query ? "NO MATCH" : "SCANNING..."
        color: Theme.dim; font.family: Theme.display; font.pixelSize: 12; font.letterSpacing: 2
    }
    Flickable {
        id: list
        visible: Networking.wifiEnabled
        x: 16; y: 66; width: parent.width - 32
        height: menu.maxRows * 34
        contentHeight: rows.height
        clip: true; boundsBehavior: Flickable.StopAtBounds
        onMovementEnded: if (contentY === 0) menu.refresh()
        Column {
        id: rows
        width: list.width; spacing: 4
        Repeater {
        model: menu.nets
        delegate: Column {
            id: row
            required property var modelData
            readonly property bool open: menu.sel === modelData
            width: list.width; spacing: 4
            MenuRow {
                icon: Logic.wifiIcon(true, row.modelData.signalStrength)
                label: row.modelData.name
                info: row.modelData.stateChanging ? "..." : row.modelData.connected ? "LINKED" : row.modelData.known ? "SAVED" : ""
                extraIcon: menu.secured(row.modelData) ? "lock" : ""
                active: row.modelData.connected || row.open
                onClicked: menu.select(row.modelData)
            }
            Row {
                visible: row.open
                x: 32; spacing: 6; height: visible ? 24 : 0
                MenuBtn {
                    visible: row.modelData.connected
                    label: menu.armed === "disc" ? "CONFIRM" : "DISCONNECT"
                    onClicked: menu.confirm("disc", () => row.modelData.disconnect())
                }
                MenuBtn {
                    visible: !row.modelData.connected && !menu.askPsk
                    label: "CONNECT"
                    onClicked: {
                        if (row.modelData.known || !menu.secured(row.modelData)) row.modelData.connect()
                        else { menu.askPsk = true; psk.text = ""; psk.forceActiveFocus() }
                    }
                }
                Rectangle {
                    visible: menu.askPsk && !row.modelData.connected
                    width: 150; height: 24; color: "#0a0b10"; border { width: 1; color: Theme.red }
                    TextInput {
                        id: psk
                        anchors { fill: parent; leftMargin: 6; rightMargin: 6 }
                        verticalAlignment: TextInput.AlignVCenter
                        echoMode: TextInput.Password; color: Theme.fg; font.family: Theme.display; font.pixelSize: 12; clip: true
                        onAccepted: if (text) { row.modelData.connectWithPsk(text); menu.askPsk = false }
                        Text { visible: !parent.text; text: "PASSWORD"; color: Theme.dim; font: parent.font; anchors.verticalCenter: parent.verticalCenter }
                    }
                }
                MenuBtn {
                    visible: menu.askPsk && !row.modelData.connected
                    label: "JOIN"
                    onClicked: if (psk.text) { row.modelData.connectWithPsk(psk.text); menu.askPsk = false }
                }
                MenuBtn {
                    visible: row.modelData.known && !menu.askPsk
                    label: "FORGET"
                    onClicked: { row.modelData.forget(); menu.sel = null }
                }
            }
        }
        }
        }
    }
}
