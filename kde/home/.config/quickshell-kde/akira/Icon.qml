import QtQuick
import QtQuick.Shapes
import "icons.js" as Icons

// 16-unit SVG paths scaled to `size`. Rendered through a layer: with QT_QUICK_BACKEND=software a bare Shape
// ignores its parent's clip (icons trail outside scrolled lists); a layer texture is clipped like an image.
Item {
    id: root
    property string name: ""
    property color color: Theme.fg
    property int size: 16
    width: size; height: size
    layer.enabled: true

    readonly property var entries: Icons.ICONS[name] || []

    Shape {
        width: 16; height: 16
        transform: Scale { xScale: root.size / 16; yScale: root.size / 16 }
        // Shape cannot take a Repeater, so use fixed slots (icons have at most 4 entries)
        component Slot: ShapePath {
            property int idx: 0
            readonly property var e: idx < root.entries.length ? root.entries[idx] : null
            fillColor: e && e.fill ? root.color : "transparent"
            strokeColor: e && !e.fill ? root.color : "transparent"
            strokeWidth: e && e.w ? e.w : 1.5
            capStyle: ShapePath.SquareCap
            joinStyle: ShapePath.MiterJoin
            PathSvg { path: e ? e.d : "" }
        }
        Slot { idx: 0 }
        Slot { idx: 1 }
        Slot { idx: 2 }
        Slot { idx: 3 }
    }
}
