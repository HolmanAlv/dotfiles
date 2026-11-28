// DELIBERATE DUPLICATION of kde/home/.config/quickshell-kde/akira/Tag.qml (red tag with a cut right edge).
// SDDM's greeter cannot import the Quickshell "akira" module, so this is a small local copy with the
// colors as plain properties instead of the Theme singleton. Keep the look in sync by hand.
import QtQuick
import QtQuick.Shapes

Item {
    id: root
    property string text: ""
    property color color: "#e0262b"
    property string fontFamily: "Chakra Petch"
    property real fontSize: 11
    height: Math.round(fontSize * 1.65)
    width: label.implicitWidth + 5 + height * 0.75   // right padding clears the 45° cut (CJK glyphs run wide)

    Shape {
        anchors.fill: parent
        ShapePath {
            fillColor: root.color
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
        font.family: root.fontFamily
        font.bold: true
        font.pixelSize: Math.round(root.fontSize)
    }
}
