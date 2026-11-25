import QtQuick
import QtQuick.Shapes
import "logic.js" as Logic

Item {
    id: root
    property string tab: ""
    property string tabRight: ""
    property string brackets: ""
    property int chamfer: Theme.chamfer
    property color fillColor: Theme.panelAlpha
    property color borderColor: Theme.line2
    property real borderWidth: 1.5
    default property alias content: holder.data

    readonly property var pts: Logic.cutPolygon(width, height, chamfer,
        Logic.cornerCuts(tab !== "", brackets)).map(function (p) { return Qt.point(p[0], p[1]); })

    Shape {
        anchors.fill: parent
        ShapePath {
            fillColor: root.fillColor
            strokeColor: root.borderColor
            strokeWidth: root.borderWidth
            joinStyle: ShapePath.MiterJoin
            PathPolyline { path: root.pts.concat([root.pts[0]]) }
        }
    }

    Item { id: holder; anchors.fill: parent }

    Tag { visible: root.tab !== ""; text: root.tab; x: 0; y: 0 }
    Text {
        visible: root.tabRight !== ""
        text: root.tabRight
        color: Theme.dim
        font.family: Theme.display
        font.pixelSize: 10
        anchors { right: parent.right; rightMargin: root.chamfer + 4; top: parent.top; topMargin: 3 }
    }

    // 9x9 red L-marks, 2 px, inset 4 px in the square corners
    component Mark: Item {
        property bool flipX: false
        property bool flipY: false
        width: 9; height: 9
        Rectangle { color: Theme.red; width: 9; height: 2; y: parent.flipY ? 7 : 0 }
        Rectangle { color: Theme.red; width: 2; height: 9; x: parent.flipX ? 7 : 0 }
    }
    Mark { visible: root.brackets === "main"; x: 4; y: 4 }
    Mark { visible: root.brackets === "main"; flipX: true; flipY: true; x: root.width - 13; y: root.height - 13 }
    Mark { visible: root.brackets === "mirror"; flipX: true; x: root.width - 13; y: 4 }
    Mark { visible: root.brackets === "mirror"; flipY: true; x: 4; y: root.height - 13 }
}
