// Preview harness for the SDDM theme: mocks the context objects SDDM provides, then loads Main.qml.
//   QT_QUICK_BACKEND=software qml6 akira/tests/sddm-preview/Preview.qml
// Demo script: types 5 chars at 2 s, Enter at 4 s (mock login -> loginFailed), types 3 more at 6.5 s.
import QtQuick
import QtQuick.Window

Window {
    id: win
    width: 1280; height: 720
    visible: true
    title: "sddm-preview"
    color: "black"
    Component.onCompleted: console.log("preview up")

    QtObject {
        id: sddm
        signal loginFailed()
        signal loginSucceeded()
        property bool canReboot: true
        property bool canPowerOff: true
        function login(user, password, session) {
            console.log("MOCK login user=" + user + " pwlen=" + password.length + " session=" + session);
            failTimer.start();
        }
        function reboot() { console.log("MOCK reboot"); }
        function powerOff() { console.log("MOCK powerOff"); }
    }
    Timer { id: failTimer; interval: 300; onTriggered: { console.log("MOCK emit loginFailed"); sddm.loginFailed(); } }

    ListModel {
        id: userModel
        property int lastIndex: 0
        property string lastUser: "holman"
        ListElement { name: "holman"; realName: "Holman"; icon: "" }
    }
    ListModel {
        id: sessionModel
        property int lastIndex: 0
        ListElement { name: "Hyprland (uwsm-managed)"; file: "hyprland-uwsm.desktop" }
        ListElement { name: "Hyprland"; file: "hyprland.desktop" }
    }
    QtObject { id: config; property string background: "background.png" }
    QtObject {
        id: keyboard
        property bool capsLock: false
        property int currentLayout: 0
        property var layouts: [{ shortName: "us" }]
    }

    Loader {
        id: loader
        anchors.fill: parent
        source: "../../system/usr/share/sddm/themes/akira/Main.qml"
        onStatusChanged: console.log("Loader status " + status + " (1=Ready 3=Error)")
    }

    Timer { interval: 2000; running: true; onTriggered: if (loader.item) loader.item.pwField.text = "abcde" }
    Timer { interval: 4000; running: true; onTriggered: if (loader.item) loader.item.pwField.accepted() }
    Timer { interval: 6500; running: true; onTriggered: if (loader.item) loader.item.pwField.text = "xyz" }
}
