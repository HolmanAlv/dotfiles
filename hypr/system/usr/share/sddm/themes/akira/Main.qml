// Akira SDDM theme (API 2.0, Qt 6): NETWATCH login screen. Same visual language as the Quickshell lock.
// Context objects from SDDM: sddm, userModel, sessionModel, config, keyboard.
import QtQuick

Rectangle {
    id: root
    color: "#07080c"
    focus: true

    readonly property color fg: "#d9dce4"
    readonly property color dim: "#6b7080"
    readonly property color red: "#e0262b"
    readonly property color cyan: "#3fd0d8"
    readonly property color amber: "#f0a040"
    readonly property string display: "Chakra Petch"
    readonly property string jp: "Noto Sans CJK JP"
    readonly property real u: width / 100 * 0.75   // 1 "cqw" of the mockup, at 75 %: full size felt too big on the 27" monitor (2026-11-27)
    readonly property real kSize: Math.max(10, 1.05 * u)

    property alias pwField: pwInput               // used by tests/sddm-preview
    property int failed: 0
    property int sessionIndex: 0
    property var now: new Date()
    readonly property string userName: userRep.count > 0 && userModel.lastUser === "" ? userRep.itemAt(0).nm : userModel.lastUser
    readonly property string sessionName: sessRep.count > sessionIndex && sessRep.itemAt(sessionIndex) ? sessRep.itemAt(sessionIndex).nm : ""

    Repeater { id: userRep; model: userModel; Item { property string nm: model.name } }
    Repeater { id: sessRep; model: sessionModel; Item { property string nm: model.name } }

    Component.onCompleted: {
        // Default: Hyprland via uwsm when present, else the last used session.
        sessionIndex = sessionModel.lastIndex >= 0 ? sessionModel.lastIndex : 0;
        for (var i = 0; i < sessRep.count; i++) {
            var n = sessRep.itemAt(i).nm.toLowerCase();
            if (n.indexOf("hyprland") >= 0 && n.indexOf("uwsm") >= 0) { sessionIndex = i; break; }
        }
        pwInput.forceActiveFocus();
    }

    Timer { interval: 1000; running: true; repeat: true; onTriggered: root.now = new Date() }

    Connections {
        target: sddm
        function onLoginFailed() {
            root.failed++;
            pwInput.text = "";
            shake.restart();
            pwInput.forceActiveFocus();
        }
    }

    // ---- background ----
    Image {
        anchors.fill: parent
        source: config.background
        fillMode: Image.PreserveAspectCrop
    }
    Rectangle { anchors.fill: parent; color: "#05060a"; opacity: 0.35 }
    Rectangle {  // vignette: darker toward top and bottom edges
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: "#cc05060a" }
            GradientStop { position: 0.3; color: "transparent" }
            GradientStop { position: 0.7; color: "transparent" }
            GradientStop { position: 1.0; color: "#cc05060a" }
        }
    }
    MouseArea { anchors.fill: parent; onClicked: pwInput.forceActiveFocus() }

    // ---- top left ----
    Column {
        x: 2.2 * root.u; y: 2.2 * root.u
        spacing: 0.6 * root.u
        Canvas {  // red hazard stripes
            width: 9 * root.u; height: 0.9 * root.u
            onPaint: {
                var c = getContext("2d");
                c.clearRect(0, 0, width, height);
                c.fillStyle = "#e0262b";
                var step = 1.0 * root.u, bar = 0.55 * root.u, sk = height * Math.tan(35 * Math.PI / 180);
                for (var x = -sk; x < width; x += step) {
                    c.beginPath();
                    c.moveTo(x + sk, 0); c.lineTo(x + sk + bar, 0); c.lineTo(x + bar, height); c.lineTo(x, height);
                    c.closePath(); c.fill();
                }
            }
        }
        Text {
            textFormat: Text.StyledText
            text: "NETWATCH // NODE <font color='" + root.fg + "'>NITROCACHY</font>"
            color: root.dim; font.family: root.display; font.pixelSize: root.kSize; font.letterSpacing: root.kSize * 0.22
        }
        Text {
            text: "起動完了 // 認証待ち"
            color: root.cyan; font.family: root.jp; font.pixelSize: root.kSize; font.letterSpacing: root.kSize * 0.06
        }
    }

    // ---- top right: session selector (click cycles sessionModel) ----
    Text {
        id: sessLabel
        anchors { right: parent.right; rightMargin: 2.2 * root.u; top: parent.top; topMargin: 2.2 * root.u }
        textFormat: Text.StyledText
        text: "SESSION // <font color='" + root.fg + "'>" + root.sessionName.toUpperCase() + "</font> ▾"
        color: root.dim; font.family: root.display; font.pixelSize: root.kSize; font.letterSpacing: root.kSize * 0.22
        MouseArea {
            anchors.fill: parent; anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            onClicked: { if (sessRep.count > 0) root.sessionIndex = (root.sessionIndex + 1) % sessRep.count; pwInput.forceActiveFocus(); }
        }
    }

    // ---- clock ----
    // Every digit sits in a fixed-width box so the clock never jitters.
    component Digits: Row {
        id: dr
        property string str
        property string family
        property real size
        property color color
        TextMetrics { id: zero; text: "0"; font.family: dr.family; font.bold: true; font.pixelSize: dr.size }
        Repeater {
            model: dr.str.split("")
            Text {
                required property string modelData
                width: /\d/.test(modelData) ? zero.advanceWidth : implicitWidth
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: dr.color; font: zero.font
            }
        }
    }
    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.20
        spacing: 1.4 * root.u
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 0.4 * root.u
            Digits { str: Qt.formatTime(root.now, "HH:mm"); family: root.display; size: 11 * root.u; color: root.fg }
            Digits { str: Qt.formatTime(root.now, "ss"); family: root.display; size: 3 * root.u; color: root.red; y: 1.2 * root.u }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale("es_CO").toString(root.now, "dd.MM.yy ddd").toUpperCase()   // es_CO day names, as LC_TIME in the session
            color: root.fg; font.family: root.display; font.pixelSize: root.kSize; font.letterSpacing: root.kSize * 0.22
        }
    }

    // ---- auth box ----
    Item {
        id: authWrap
        width: 31 * root.u; height: 12.5 * root.u
        x: (root.width - width) / 2
        y: root.height * 0.54

        SequentialAnimation {
            id: shake
            NumberAnimation { target: authWrap; property: "x"; to: (root.width - authWrap.width) / 2 - 1.2 * root.u; duration: 50 }
            NumberAnimation { target: authWrap; property: "x"; to: (root.width - authWrap.width) / 2 + 1.2 * root.u; duration: 70 }
            NumberAnimation { target: authWrap; property: "x"; to: (root.width - authWrap.width) / 2 - 0.8 * root.u; duration: 70 }
            NumberAnimation { target: authWrap; property: "x"; to: (root.width - authWrap.width) / 2 + 0.8 * root.u; duration: 70 }
            NumberAnimation { target: authWrap; property: "x"; to: (root.width - authWrap.width) / 2; duration: 50 }
        }

        CutPanel {
            id: panel
            anchors.fill: parent
            tab: "WHOAMI // 01"
            tabRight: "USER 1/1"
            chamfer: Math.round(1.2 * root.u)
            fontFamily: root.display

            Column {
                anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 3.2 * root.u }
                spacing: 1.1 * root.u
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.userName.toUpperCase()
                    color: root.fg; font.family: root.display; font.pixelSize: 1.6 * root.u; font.letterSpacing: 1.6 * root.u * 0.2
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 0.35 * root.u
                    Repeater {
                        model: 12
                        Rectangle {
                            readonly property bool filled: index < pwInput.text.length
                            width: 1.5 * root.u; height: 2 * root.u
                            color: filled ? "#33e0262b" : "transparent"
                            border.width: 1; border.color: filled ? root.red : "#3a3f50"
                            Rectangle {
                                visible: parent.filled
                                width: 0.45 * root.u; height: width; color: root.red
                                anchors.centerIn: parent
                            }
                        }
                    }
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "FAILED " + root.failed
                    color: root.failed > 0 ? root.red : root.dim
                    font.family: root.display; font.pixelSize: Math.max(9, 0.9 * root.u); font.letterSpacing: Math.max(9, 0.9 * root.u) * 0.22
                }
            }
        }
    }

    // password capture: invisible, always focused
    TextInput {
        id: pwInput
        echoMode: TextInput.Password
        width: 1; height: 1; opacity: 0
        focus: true
        onAccepted: if (text.length > 0) sddm.login(root.userName, text, root.sessionIndex)
        Keys.onEscapePressed: text = ""
    }

    // ---- power buttons ----
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        y: authWrap.y + authWrap.height + 1.6 * root.u
        spacing: 1 * root.u
        Repeater {
            model: [{ label: "REBOOT", reboot: true }, { label: "SHUTDOWN", reboot: false }]
            Rectangle {
                width: btnText.implicitWidth + 3.2 * root.u; height: btnText.implicitHeight + 1.2 * root.u
                color: btnMouse.containsMouse ? "#33e0262b" : "transparent"
                border.width: 1; border.color: "#88e0262b"
                Text {
                    id: btnText
                    anchors.centerIn: parent
                    text: modelData.label
                    color: root.red; font.family: root.display
                    font.pixelSize: Math.max(9, 0.9 * root.u); font.letterSpacing: Math.max(9, 0.9 * root.u) * 0.24
                }
                MouseArea {
                    id: btnMouse
                    anchors.fill: parent; hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.reboot ? sddm.reboot() : sddm.powerOff()
                }
            }
        }
    }

    // ---- bottom left: caps + keyboard layout ----
    Row {
        x: 2.2 * root.u
        anchors.bottom: parent.bottom; anchors.bottomMargin: 2 * root.u
        spacing: 2 * root.u
        Text {
            textFormat: Text.StyledText
            text: "CAPS <font color='" + (keyboard.capsLock ? root.amber : root.fg) + "'>" + (keyboard.capsLock ? "ON" : "OFF") + "</font>"
            color: root.dim; font.family: root.display; font.pixelSize: root.kSize; font.letterSpacing: root.kSize * 0.22
        }
        Text {
            textFormat: Text.StyledText
            readonly property string kb: keyboard.layouts && keyboard.layouts.length > keyboard.currentLayout && keyboard.layouts[keyboard.currentLayout]
                ? keyboard.layouts[keyboard.currentLayout].shortName.toUpperCase() : "--"
            text: "KB <font color='" + root.fg + "'>" + kb + "</font>"
            color: root.dim; font.family: root.display; font.pixelSize: root.kSize; font.letterSpacing: root.kSize * 0.22
        }
    }
}
