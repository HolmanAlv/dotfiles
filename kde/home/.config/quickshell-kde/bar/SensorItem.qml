import Quickshell
import QtQuick
import "../akira"

Item {
    id: root
    property string icon
    property real ratio: -1          // < 0: no meter
    property string valueText
    property string lvl: "normal"
    property string tip

    implicitWidth: row.implicitWidth + 16
    height: Theme.barHeight

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 6
        Icon { name: root.icon; color: Theme.levelColor(root.lvl); size: 14; anchors.verticalCenter: parent.verticalCenter }
        Row {
            visible: root.ratio >= 0
            spacing: 2
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: 5
                delegate: Rectangle {
                    required property int index
                    width: 3; height: 11
                    color: index < Logic.segments(root.ratio, 5) ? Theme.levelColor(root.lvl) : Theme.line2
                }
            }
        }
        Text {
            text: root.valueText
            color: Theme.fg
            font.family: Theme.mono; font.pixelSize: 11
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    HoverHandler { id: hover }
    PopupWindow {
        visible: hover.hovered
        anchor.item: root
        anchor.edges: Edges.Bottom
        anchor.gravity: Edges.Bottom
        anchor.rect: Qt.rect(0, 0, root.width, root.height + 2)
        implicitWidth: tipText.implicitWidth + 28
        implicitHeight: tipText.implicitHeight + 16
        color: "transparent"
        CutPanel {
            anchors.fill: parent
            chamfer: 8
            Text {
                id: tipText
                anchors.centerIn: parent
                text: root.tip
                color: Theme.fg
                font.family: Theme.mono; font.pixelSize: 11
            }
        }
    }
}
