import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string text: ""
    height: 18
    property real fontSize: 11
    width: label.implicitWidth + 5 + height * 0.75   // right padding clears the 45° cut (CJK glyphs run wide)

    Shape {
        anchors.fill: parent
        ShapePath {
            fillColor: Theme.red
            strokeColor: "transparent"
            PathPolyline {
                path: [Qt.point(0, 0), Qt.point(root.width, 0),
                       Qt.point(root.width - root.height / 2, root.height), Qt.point(0, root.height)]
            }
        }
    }
    Text {
        id: label
        x: 5
        anchors.verticalCenter: parent.verticalCenter
        text: root.text
        color: "black"
        font.family: Theme.display
        font.bold: true
        font.hintingPreference: Font.PreferFullHinting
        font.pixelSize: Math.round(root.fontSize)
    }
}
