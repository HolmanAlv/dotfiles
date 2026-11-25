import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Controls
import "../akira"

Item {
    id: root
    implicitWidth: row.implicitWidth
    height: Theme.barHeight

    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property var loc: Qt.locale((Quickshell.env("LC_TIME") || "").split(".")[0])   // day/month names follow LC_TIME (es_CO), not LANG
    FontMetrics { id: fm19; font.family: Theme.display; font.pixelSize: 19; font.bold: true }
    FontMetrics { id: fm13; font.family: Theme.display; font.pixelSize: 13; font.bold: true }

    // Digits sit in fixed-width boxes so the clock never jitters.
    component Digits: Row {
        property string str
        property var fm
        property color color: Theme.fg
        Repeater {
            model: parent.str.split("")
            delegate: Text {
                required property string modelData
                width: /\d/.test(modelData) ? parent.fm.advanceWidth("0") : implicitWidth
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: parent.color
                font.family: Theme.display; font.bold: true; font.pixelSize: parent.fm.font.pixelSize
            }
        }
    }

    FontMetrics { id: fmD; font.family: Theme.display; font.pixelSize: 11 }

    // Seconds and date are baseline-aligned to the big digits by hand (Row has no baseline anchoring).
    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 3
        Digits { str: Qt.formatTime(clock.date, "HH:mm"); fm: fm19 }
        Digits { y: fm19.ascent - fm13.ascent; str: Qt.formatTime(clock.date, "ss"); fm: fm13; color: Theme.red }
        Item { width: 7; height: 1 }
        Text {
            y: fm19.ascent - fmD.ascent
            text: root.loc.toString(clock.date, "ddd dd.MM.yy").toUpperCase()
            color: Theme.dim
            font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 1.7
        }
    }

    MouseArea {
        anchors.fill: parent
        onClicked: if (cal.visible) cal.visible = false; else if (Date.now() - cal.closedAt > 250) cal.visible = true
    }

    property var screen
    PanelWindow {
        id: cal
        screen: root.screen
        property double closedAt: 0
        onVisibleChanged: if (!visible) closedAt = Date.now()
        visible: false
        anchors.top: true
        margins.top: Theme.barHeight + 4
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        implicitWidth: 260
        implicitHeight: 262
        color: "transparent"

        HyprlandFocusGrab { windows: [cal]; active: cal.visible; onCleared: cal.visible = false }

        CutPanel {
            anchors.fill: parent
            brackets: "main"
            borderColor: Qt.alpha(Theme.red, 0.4)
            borderWidth: 1
            Column {
                anchors { fill: parent; margins: 18 }
                spacing: 6
                Text {
                    text: root.loc.toString(clock.date, "MMMM yyyy").toUpperCase()
                    color: Theme.dim
                    font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 2
                }
                DayOfWeekRow {
                    width: parent.width; height: 22
                    locale: root.loc
                    delegate: Text {
                        required property string shortName
                        text: shortName.toUpperCase()
                        horizontalAlignment: Text.AlignHCenter
                        color: Theme.dim
                        font.family: Theme.display; font.pixelSize: 10
                    }
                }
                MonthGrid {
                    width: parent.width; height: 168
                    month: clock.date.getMonth()
                    year: clock.date.getFullYear()
                    locale: root.loc
                    delegate: Text {
                        required property var model
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: model.day
                        opacity: model.month === clock.date.getMonth() ? 1 : 0.25
                        color: model.today ? Theme.red : Theme.fg
                        font.family: Theme.mono; font.pixelSize: 12; font.bold: model.today
                    }
                }
            }
        }
    }
}
