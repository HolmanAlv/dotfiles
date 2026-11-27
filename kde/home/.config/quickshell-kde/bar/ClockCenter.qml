import Quickshell
import QtQuick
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
        onClicked: cal.toggle()
    }
    function toggleCalendar() { cal.toggle() }
    PopupLoader { id: cal; CalendarMenu { target: root; loc: root.loc; today: clock.date; onDismissed: cal.close() } }

    property var screen
}
