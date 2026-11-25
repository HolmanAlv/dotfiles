import QtQuick
import Quickshell
import "akira"
import "akira/icons.js" as Icons

FloatingWindow {
    implicitWidth: 900; implicitHeight: 500
    color: Theme.asphalt

    CutPanel { x: 20; y: 20; width: 200; height: 90 }
    CutPanel { x: 240; y: 20; width: 200; height: 90; tab: "NOTIF // DISCORD"; tabRight: "12:04" }
    CutPanel { x: 460; y: 20; width: 200; height: 90; brackets: "main" }
    CutPanel { x: 680; y: 20; width: 200; height: 90; brackets: "mirror" }
    // dock shape: top-left cut, bottom-left bracket, right edge square
    CutPanel { x: 20; y: 380; width: 52; height: 100; chamfer: 14; borderColor: "#88e0262b"
        cutsOverride: ({ tl: true, tr: false, br: false, bl: false }); bracketCorners: ["bl"] }
    Tag { x: 20; y: 140; text: "NC//01" }
    Flow {
        x: 20; y: 190; width: 860; spacing: 14
        Repeater {
            model: Object.keys(Icons.ICONS)
            Icon { name: modelData; size: 32; color: Theme.fg }
        }
    }
}
