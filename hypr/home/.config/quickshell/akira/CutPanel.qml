import QtQuick
import QtQuick.Shapes
import "logic.js" as Logic

Item {
    id: root
    property string tab: ""
    property string tabRight: ""
    property color tabRightColor: Theme.dim
    property string brackets: ""
    property int chamfer: Theme.chamfer
    property color fillColor: Theme.panelAlpha
    property color borderColor: Theme.line2
    property real borderWidth: 1.5
    property var cutsOverride: null      // e.g. {tl:true,tr:false,br:false,bl:false}; replaces Logic.cornerCuts
    property var bracketCorners: []      // extra bracket corners: "tl" "tr" "br" "bl"
    default property alias content: holder.data

    // Polygon inset by half the stroke so the whole border stays inside the item.
    readonly property var pts: Logic.cutPolygon(width - borderWidth, height - borderWidth, chamfer,
        cutsOverride || Logic.cornerCuts(tab !== "", brackets)).map(function (p) {
            return Qt.point(p[0] + borderWidth / 2, p[1] + borderWidth / 2); })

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
        color: root.tabRightColor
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
    function has(c) { return bracketCorners.indexOf(c) >= 0 }
    Mark { visible: root.brackets === "main" || root.has("tl"); x: 4; y: 4 }
    Mark { visible: root.brackets === "main" || root.has("br"); flipX: true; flipY: true; x: root.width - 13; y: root.height - 13 }
    Mark { visible: root.brackets === "mirror" || root.has("tr"); flipX: true; x: root.width - 13; y: 4 }
    Mark { visible: root.brackets === "mirror" || root.has("bl"); flipY: true; x: 4; y: root.height - 13 }
}
