import QtQuick
import "../akira"

// One list row: icon, label, optional right-hand text; red edge when active.
Rectangle {
    id: r
    property string icon
    property string label
    property string info
    property string extraIcon        // e.g. "lock"
    property bool active: false
    signal clicked
    width: parent ? parent.width : 300
    height: 30
    color: hover.hovered ? "#14161f" : "#0a0b10"
    border { width: 1; color: active ? Qt.alpha(Theme.red, 0.5) : Theme.line }
    Rectangle { visible: r.active; width: 2; height: parent.height; color: Theme.red }
    HoverHandler { id: hover }
    Icon { id: ic; visible: r.icon !== ""; x: 10; anchors.verticalCenter: parent.verticalCenter
           name: r.icon; size: 14; color: r.active ? Theme.red : Theme.fg }
    Text {
        x: 32; anchors.verticalCenter: parent.verticalCenter
        width: parent.width - 32 - rt.implicitWidth - (r.extraIcon !== "" ? 30 : 16)
        text: r.label; elide: Text.ElideRight; color: r.active ? Theme.fg : "#c9ccd5"
        font.family: Theme.display; font.pixelSize: 13
    }
    Text {
        id: rt
        anchors { right: parent.right; rightMargin: r.extraIcon !== "" ? 28 : 10; verticalCenter: parent.verticalCenter }
        text: r.info; color: Theme.dim
        font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 1
    }
    Icon { visible: r.extraIcon !== ""; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
           name: r.extraIcon; size: 12; color: Theme.dim }
    MouseArea { anchors.fill: parent; onClicked: r.clicked() }
}
