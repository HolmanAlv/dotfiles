// DELIBERATE DUPLICATION of kde/home/.config/quickshell-kde/akira/CutPanel.qml (+ Logic.cutPolygon).
// SDDM's greeter cannot import the Quickshell "akira" module, so the cut-corner panel is re-created
// here, reduced to what the login box needs: optional tab (top-left, so that corner stays square),
// optional right-hand label, and chamfered other corners. Keep the look in sync by hand.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string tab: ""
    property string tabRight: ""
    property int chamfer: 13
    property color fillColor: "#ee0b0c11"
    property color borderColor: "#99e0262b"
    property color dimColor: "#6b7080"
    property string fontFamily: "Chakra Petch"
    property real borderWidth: 1.5
    default property alias content: holder.data

    // Same as Logic.cutPolygon with cuts {tl: tab === "", tr, br, bl}, inset by half the stroke.
    readonly property var pts: {
        var w = width - borderWidth, h = height - borderWidth, c = chamfer, o = borderWidth / 2;
        var p = tab === "" ? [[c, 0]] : [[0, 0]];
        p.push([w - c, 0], [w, c], [w, h - c], [w - c, h], [c, h], [0, h - c]);
        if (tab === "") p.push([0, c]);
        return p.map(function (q) { return Qt.point(q[0] + o, q[1] + o); });
    }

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

    Tag { visible: root.tab !== ""; text: root.tab; fontFamily: root.fontFamily; x: 0; y: 0 }
    Text {
        visible: root.tabRight !== ""
        text: root.tabRight
        color: root.dimColor
        font.family: root.fontFamily
        font.pixelSize: 10
        font.letterSpacing: 1.8
        anchors { right: parent.right; rightMargin: root.chamfer + 4; top: parent.top; topMargin: 3 }
    }
}
