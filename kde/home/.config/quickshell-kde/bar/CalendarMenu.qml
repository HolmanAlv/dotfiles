import Quickshell
import QtQuick
import QtQuick.Controls
import "../akira"

// Clock popup: days / months / years views like KDE's calendar. Arrows and the wheel step one month,
// year or decade; TODAY jumps back.
StatusMenu {
    id: menu
    property var loc: Qt.locale()
    property date today: new Date()
    property int year: today.getFullYear()
    property int month: today.getMonth()
    property string view: "days"
    readonly property int decade: year - year % 10

    tab: "CALENDAR // 暦"
    tabRight: loc.toString(today, "ddd dd.MM.yy").toUpperCase()
    implicitWidth: 320
    bodyHeight: 268

    function step(d) {
        if (view === "days") { const t = Logic.monthShift(year, month, d); year = t.year; month = t.month }
        else year += view === "months" ? d : 10 * d
    }
    function goToday() { year = today.getFullYear(); month = today.getMonth(); view = "days" }

    component Arrow: Item {
        property int dir
        width: 22; height: 24
        Icon { anchors.centerIn: parent; name: "chev"; size: 14; rotation: parent.dir < 0 ? 90 : -90
               color: ma.containsMouse ? Theme.red : Theme.fg }
        MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; onClicked: menu.step(parent.dir) }
    }
    // Month / year cell of the months and years views
    component Pick: Rectangle {
        property string label
        property bool current: false
        property bool faded: false
        signal picked
        width: (body.width - 16) / 3; height: 40
        color: hov.hovered ? "#14161f" : "transparent"
        border { width: 1; color: current ? Theme.red : hov.hovered ? Theme.line2 : "transparent" }
        HoverHandler { id: hov }
        Text { anchors.centerIn: parent; text: parent.label; color: parent.current ? Theme.red : Theme.fg
               opacity: parent.faded ? 0.3 : 1; font.family: Theme.display; font.pixelSize: 13; font.letterSpacing: 1 }
        MouseArea { anchors.fill: parent; onClicked: parent.picked() }
    }

    Item {
        id: body
        x: 16; y: 32; width: parent.width - 32; height: menu.bodyHeight - 6
        // Wheel anywhere on the calendar steps month / year / decade; clicks pass through.
        MouseArea { anchors.fill: parent; z: 10; acceptedButtons: Qt.NoButton; onWheel: w => menu.step(w.angleDelta.y > 0 ? -1 : 1) }

        Text {
            id: title
            height: 24; verticalAlignment: Text.AlignVCenter
            text: (menu.view === "days" ? menu.loc.standaloneMonthName(menu.month) + " " + menu.year
                 : menu.view === "months" ? String(menu.year) : menu.decade + " – " + (menu.decade + 9)).toUpperCase()
            color: Theme.fg; font.family: Theme.display; font.pixelSize: 14; font.letterSpacing: 2
        }
        Row {
            anchors.right: parent.right; spacing: 4
            Arrow { dir: -1 }
            MenuBtn { label: "TODAY"; onClicked: menu.goToday() }
            Arrow { dir: 1 }
        }
        Row {
            id: tabs
            y: 30; spacing: 6
            Repeater {
                model: [["days", "DAYS"], ["months", "MONTHS"], ["years", "YEARS"]]
                delegate: MenuBtn { required property var modelData; label: modelData[1]; on: menu.view === modelData[0]
                                    onClicked: menu.view = modelData[0] }
            }
        }

        Item {
            id: page
            y: 62; width: parent.width; height: parent.height - 62

            Column {
                visible: menu.view === "days"
                width: parent.width
                DayOfWeekRow {
                    width: parent.width; height: 22
                    locale: menu.loc
                    delegate: Text {
                        required property string shortName
                        text: shortName.toUpperCase(); horizontalAlignment: Text.AlignHCenter
                        color: Theme.dim; font.family: Theme.display; font.pixelSize: 10
                    }
                }
                MonthGrid {
                    width: parent.width; height: page.height - 22
                    month: menu.month; year: menu.year; locale: menu.loc
                    delegate: Rectangle {
                        required property var model
                        readonly property bool isToday: model.day === menu.today.getDate() && model.month === menu.today.getMonth()
                                                        && model.year === menu.today.getFullYear()
                        color: "transparent"
                        border { width: isToday ? 1 : 0; color: Theme.red }
                        Text {
                            anchors.centerIn: parent; text: parent.model.day
                            opacity: parent.model.month === menu.month ? 1 : 0.25
                            color: parent.isToday ? Theme.red : Theme.fg
                            font.family: Theme.mono; font.pixelSize: 12; font.bold: parent.isToday
                        }
                    }
                }
            }
            Grid {
                visible: menu.view === "months"
                columns: 3; spacing: 8
                Repeater {
                    model: 12
                    delegate: Pick {
                        required property int index
                        label: menu.loc.standaloneMonthName(index, Locale.ShortFormat).toUpperCase()
                        current: menu.year === menu.today.getFullYear() && index === menu.today.getMonth()
                        onPicked: { menu.month = index; menu.view = "days" }
                    }
                }
            }
            Grid {
                visible: menu.view === "years"
                columns: 3; spacing: 8
                Repeater {
                    model: 12
                    delegate: Pick {
                        required property int index
                        readonly property int yr: menu.decade - 1 + index
                        label: String(yr)
                        faded: index === 0 || index === 11
                        current: yr === menu.today.getFullYear()
                        onPicked: { menu.year = yr; menu.view = "months" }
                    }
                }
            }
        }
    }
}
