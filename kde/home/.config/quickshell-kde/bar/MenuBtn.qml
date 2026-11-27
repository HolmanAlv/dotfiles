import QtQuick
import "../akira"

Rectangle {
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
