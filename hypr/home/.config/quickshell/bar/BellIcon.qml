import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import "../akira"

// Bell cell + history panel. Click: history; right click: toggle DND.
Item {
    id: root
    required property var center
    property var screen
    width: 26; height: Theme.barHeight

    Icon { anchors.centerIn: parent; name: root.center.dnd ? "bell-dnd" : "bell"; size: 16; color: root.center.dnd ? Theme.dim : Theme.fg }
    Rectangle {
        visible: root.center.unread > 0
        width: 5; height: 5; color: Theme.amber
        x: 15; y: 8
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: m => {
            if (m.button === Qt.RightButton) root.center.dnd = !root.center.dnd
            else if (hist.visible) hist.visible = false
            else if (Date.now() - hist.closedAt > 250) { root.center.markRead(); hist.visible = true }
        }
    }

    // A layer-shell window, same reason as TrayMenu.
    PanelWindow {
        id: hist
        property double closedAt: 0
        screen: root.screen
        visible: false
        onVisibleChanged: if (!visible) closedAt = Date.now()
        anchors { top: true; right: true }
        margins { top: Theme.barHeight + 4; right: 6 }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        implicitWidth: 400; implicitHeight: 440
        color: "transparent"

        HyprlandFocusGrab { windows: [hist]; active: hist.visible; onCleared: hist.visible = false }

        component Btn: Rectangle {
            id: b
            property string label
            property bool on: false
            signal clicked
            height: 24; width: t.implicitWidth + 20
            color: on ? "#22e0262b" : "transparent"
            border { width: 1; color: on ? Theme.red : Theme.line2 }
            Text { id: t; anchors.centerIn: parent; text: b.label; color: b.on ? Theme.red : Theme.dim
                   font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 1.5 }
            MouseArea { anchors.fill: parent; onClicked: b.clicked() }
        }

        CutPanel {
            anchors.fill: parent
            brackets: "main"
            tab: "NOTIF // LOG"
            tabRight: root.center.history.length + " / 50"
            Row {
                anchors { right: parent.right; rightMargin: 16; top: parent.top; topMargin: 30 }
                spacing: 8
                Btn { label: "DND"; on: root.center.dnd; onClicked: root.center.dnd = !root.center.dnd }
                Btn { label: "CLEAR"; onClicked: root.center.clearHistory() }
            }
            Text {
                visible: root.center.history.length === 0
                anchors.centerIn: parent
                text: "NO NOTIFICATIONS"
                color: Theme.dim
                font.family: Theme.display; font.pixelSize: 12; font.letterSpacing: 2
            }
            ListView {
                anchors { fill: parent; topMargin: 64; leftMargin: 16; rightMargin: 16; bottomMargin: 18 }
                clip: true
                spacing: 6
                boundsBehavior: Flickable.StopAtBounds
                model: root.center.history
                delegate: Rectangle {
                    id: row
                    required property var modelData
                    width: ListView.view.width
                    height: rc.implicitHeight + 14
                    color: "#0a0b10"
                    border { width: 1; color: Theme.line }
                    Rectangle { width: 2; height: parent.height; color: row.modelData.urgency === NotificationUrgency.Critical ? Theme.red : Theme.line2 }
                    Column {
                        id: rc
                        x: 12; y: 7; width: parent.width - 24
                        spacing: 2
                        Text {
                            width: parent.width
                            text: row.modelData.appName.toUpperCase() + "  " + Qt.formatTime(new Date(row.modelData.time), "HH:mm")
                            color: Theme.dim; elide: Text.ElideRight
                            font.family: Theme.display; font.pixelSize: 10; font.letterSpacing: 1.5
                        }
                        Text { width: parent.width; text: row.modelData.summary; color: Theme.fg; elide: Text.ElideRight
                               font.family: Theme.display; font.pixelSize: 14; font.bold: true }
                        Text { visible: text !== ""; width: parent.width; text: row.modelData.body; textFormat: Text.StyledText
                               wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; color: "#c9ccd5"; font.pixelSize: 12 }
                    }
                }
            }
        }
    }
}
