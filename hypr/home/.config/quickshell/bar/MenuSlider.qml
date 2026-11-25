import QtQuick
import "../akira"

// Volume slider 0..1 with a label; `muted` greys it.
Item {
    id: s
    property string label
    property real value: 0
    property bool muted: false
    signal moved(real v)
    width: parent ? parent.width : 300
    height: 26
    property string icon
    signal muteClicked
    Icon { x: 8; anchors.verticalCenter: parent.verticalCenter; name: s.icon; size: 14; color: s.muted ? Theme.dim : Theme.fg
           MouseArea { anchors { fill: parent; margins: -6 } onClicked: s.muteClicked() } }
    Rectangle {
        id: track
        x: 38; width: parent.width - 38 - 44; height: 4; anchors.verticalCenter: parent.verticalCenter
        color: Theme.line2
        Rectangle { width: parent.width * Math.max(0, Math.min(1, s.value)); height: parent.height
                    color: s.muted ? Theme.dim : Theme.red }
        Rectangle { x: parent.width * Math.max(0, Math.min(1, s.value)) - 3; y: -4; width: 6; height: 12
                    color: s.muted ? Theme.dim : Theme.fg }
    }
    Text { anchors { right: parent.right; verticalCenter: parent.verticalCenter }
           text: Math.round(s.value * 100) + "%"; color: Theme.fg
           font.family: Theme.display; font.pixelSize: 12 }
    MouseArea {
        x: track.x - 6; width: track.width + 12; height: parent.height
        function set(mx) { s.moved(Math.max(0, Math.min(1, (mx - 6) / track.width))) }
        onPressed: m => set(m.x)
        onPositionChanged: m => { if (pressed) set(m.x) }
    }
}
