// LockSurface.qml: one lock surface per screen (Akira lock layout, mockup lock.html poster variant).
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Shapes
import akira

WlSessionLockSurface {
    id: surf
    required property var ctx   // shell.qml's ShellRoot: text, failures, kb, eth, wlan, busy, submit(), refreshKb(), failed
    color: Theme.asphalt
    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property real u: width / 100     // 1 % of screen width (the mockup's cqw)
    readonly property real ks: Math.max(10, 1.05 * u)
    readonly property var loc: Qt.locale((Quickshell.env("LC_TIME") || "").split(".")[0])   // day names follow LC_TIME (es_CO), not LANG

    function em(s, c) { return "<font color='" + (c || Theme.fg) + "'>" + s + "</font>" }

    component K: Text {
        color: Theme.dim
        textFormat: Text.StyledText
        font.family: Theme.display
        property real size: surf.ks
        property real tracking: 0.22   // letter-spacing in em
        font.pixelSize: size
        font.letterSpacing: size * tracking
    }

    Image {
        anchors.fill: parent
        source: "file://" + Quickshell.env("HOME") + "/Pictures/Wallpapers/akira-poster-dark-blur.png"
        sourceSize: Qt.size(surf.width, surf.height)
        fillMode: Image.PreserveAspectCrop
    }
    Shape {   // radial vignette (CSS ellipse farthest-corner): transparent 30 % -> #05060acc
        width: surf.width; height: surf.width
        transform: Scale { yScale: surf.height / Math.max(1, surf.width) }
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: surf.width / 2; centerY: surf.width / 2; focalX: centerX; focalY: centerY
                centerRadius: surf.width / 2 * Math.SQRT2
                GradientStop { position: 0.3; color: "transparent" }
                GradientStop { position: 1; color: "#cc05060a" }
            }
            PathPolyline { path: [Qt.point(0, 0), Qt.point(surf.width, 0), Qt.point(surf.width, surf.width), Qt.point(0, surf.width), Qt.point(0, 0)] }
        }
    }

    // top left: hazard stripes + status
    Column {
        x: 2.2 * surf.u; y: 2.2 * surf.u
        spacing: 0.6 * surf.u
        Item {
            width: 9 * surf.u; height: 0.9 * surf.u
            clip: true
            Repeater {
                model: 11
                Rectangle {
                    required property int index
                    x: (index - 1) * surf.u; y: -surf.u
                    width: 0.45 * surf.u; height: 3 * surf.u
                    rotation: 35
                    color: Theme.red
                }
            }
        }
        Item { width: 1; height: 0.4 * surf.u }
        K { color: Theme.fg; text: "SESSION SUSPENDED " + surf.em("// LOCKED", Theme.red) }
        K { text: "セッション停止 // 認証待ち"; color: Theme.cyan; font.family: Theme.jp; tracking: 0.06 }
    }

    // top right: host / profile
    Column {
        anchors { right: parent.right; top: parent.top; margins: 2.2 * surf.u }
        spacing: 0.6 * surf.u
        K { anchors.right: parent.right; text: "HOST " + surf.em("NITROCACHY") + " // UPLINK " + surf.em("HDMI-A-1") }
        K {
            anchors.right: parent.right
            text: "PROFILE // " + surf.em(["POWER-SAVER", "BALANCED", "PERFORMANCE"][PowerProfiles.profile] || "BALANCED")
        }
    }

    // clock: every digit in a fixed-width box so the clock never jitters
    component Digits: Row {
        id: dr
        property string str
        property real size
        property real lh: 1
        property color color: Theme.fg
        TextMetrics { id: zero; text: "0"; font.family: Theme.display; font.bold: true; font.pixelSize: dr.size }
        Repeater {
            model: dr.str.split("")
            Text {
                required property string modelData
                width: /\d/.test(modelData) ? zero.advanceWidth : implicitWidth
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: dr.color
                font: zero.font
                lineHeight: dr.lh
            }
        }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0.24 * surf.height
        spacing: 0.4 * surf.u
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0.4 * surf.u
            Digits { str: Qt.formatTime(clock.date, "HH:mm"); size: 11 * surf.u; lh: 0.9 }
            Digits { y: 1.2 * surf.u; str: Qt.formatTime(clock.date, "ss"); size: 3 * surf.u; color: Theme.red }
        }
        Item { width: 1; height: 0.6 * surf.u }
        K { anchors.horizontalCenter: parent.horizontalCenter; text: "OPERATOR // " + surf.em((Quickshell.env("USER") || "").toUpperCase()) }
        K {
            anchors.horizontalCenter: parent.horizontalCenter
            text: surf.em(surf.loc.toString(clock.date, "dd.MM.yy")) + " " + surf.loc.toString(clock.date, "ddd").toUpperCase()
        }
    }

    // password box
    Item {
        id: auth
        width: 31 * surf.u
        height: box.height
        anchors.horizontalCenter: parent.horizontalCenter
        y: 0.6 * surf.height
        property real shakePhase: 0
        transform: Translate { x: 6 * Math.sin(auth.shakePhase * 6 * Math.PI) }   // 3 x 6 px
        NumberAnimation { id: shake; target: auth; property: "shakePhase"; from: 0; to: 1; duration: 300 }
        Connections { target: surf.ctx; function onFailed() { shake.restart() } }

        readonly property var mask: Logic.maskCells(surf.ctx.text.length)
        readonly property real cellGap: 0.35 * surf.u
        readonly property real cellW: Math.min(1.5 * surf.u, (width - 3.2 * surf.u - (mask.total - 1) * cellGap) / mask.total)

        CutPanel {
            id: box
            width: parent.width
            height: inner.height + 4.2 * surf.u
            chamfer: 1.2 * surf.u
            fillColor: "#e60b0c11"
            borderColor: "#99e0262b"
            cutsOverride: ({ tl: false, tr: true, br: true, bl: true })   // the tab's corner stays square

            Column {
                id: inner
                y: 2.6 * surf.u
                width: parent.width
                spacing: 1.2 * surf.u
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: auth.cellGap
                    Repeater {
                        model: auth.mask.total
                        Rectangle {
                            required property int index
                            readonly property bool filled: index < auth.mask.filled
                            width: auth.cellW; height: 2 * surf.u
                            color: filled ? "#33e0262b" : "transparent"
                            border.width: 1
                            border.color: filled ? Theme.red : "#3a3f50"
                            Rectangle {
                                visible: parent.filled
                                width: 0.45 * surf.u; height: width
                                anchors.horizontalCenter: parent.horizontalCenter
                                y: 0.75 * surf.u
                                color: Theme.red
                            }
                        }
                    }
                }
                K {
                    anchors.horizontalCenter: parent.horizontalCenter
                    size: Math.max(9, 0.9 * surf.u)
                    width: Math.min(implicitWidth, auth.width - 3.2 * surf.u)
                    wrapMode: Text.Wrap
                    horizontalAlignment: Text.AlignHCenter
                    // PAM system text (faillock lockout etc.) replaces the prompt: red for errors, amber for info
                    text: surf.ctx.pamMsg === "" ? "ENTER PASSPHRASE TO RESUME SESSION"
                        : surf.em(surf.ctx.pamMsg.toUpperCase(), surf.ctx.pamErr ? Theme.red : Theme.amber)
                }
            }
        }
        // Tab drawn here instead of CutPanel's own (that one is 18 px, too small at this scale).
        Tag {
            x: 1.5; y: 1.5
            height: 1.6 * surf.u
            fontSize: Math.max(9, 0.95 * surf.u)
            text: "AUTH // PASSPHRASE 認証"
        }
        K {
            anchors { right: parent.right; rightMargin: 1.6 * surf.u; top: parent.top; topMargin: 0.45 * surf.u }
            size: Math.max(9, 0.9 * surf.u)
            text: "FAILED " + surf.ctx.failures
        }

        TextInput {
            id: input
            Component.onCompleted: text = surf.ctx.text   // a screen added mid-typing starts with the current text
            width: 0; height: 0; opacity: 0
            focus: true
            echoMode: TextInput.Password
            readOnly: surf.ctx.busy
            onTextChanged: if (surf.ctx.text !== text) surf.ctx.text = text
            onAccepted: surf.ctx.submit()
            Keys.onEscapePressed: surf.ctx.text = ""
            Keys.onReleased: surf.ctx.refreshKb()   // refresh caps/layout after Caps Lock
            Connections { target: surf.ctx; function onTextChanged() { if (input.text !== surf.ctx.text) input.text = surf.ctx.text } }
        }
    }

    // bottom status line
    Row {
        anchors { left: parent.left; bottom: parent.bottom; leftMargin: 2.2 * surf.u; bottomMargin: 2 * surf.u }
        spacing: 2 * surf.u
        K {
            readonly property var parts: Logic.capsText(surf.ctx.kb.caps).split(" ")
            text: parts[0] + " " + surf.em(parts[1], surf.ctx.kb.caps ? Theme.amber : Theme.fg)
        }
        K { text: "KB " + surf.em(surf.ctx.kb.layout) }
        K { text: "NET " + surf.em(surf.ctx.eth ? "ETH" : surf.ctx.wlan ? "WLAN" : "OFF") }
    }
    K {
        anchors { right: parent.right; bottom: parent.bottom; rightMargin: 2.2 * surf.u; bottomMargin: 2 * surf.u }
        text: "PWR " + surf.em("AC")   // ponytail: fixed, the laptop always runs on AC; read UPower if that changes
    }
}
