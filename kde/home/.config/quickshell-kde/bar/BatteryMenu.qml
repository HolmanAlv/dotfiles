import Quickshell
import Quickshell.Services.UPower
import QtQuick
import "../akira"

// Battery popup like KDE's Power and Battery: level, state, time left, health, power profiles.
StatusMenu {
    id: menu
    readonly property var dev: UPower.displayDevice
    readonly property var bat: UPower.devices.values.find(d => d.isLaptopBattery) || null
    readonly property int pct: Math.round(dev.percentage * 100)
    readonly property bool charging: dev.state === UPowerDeviceState.Charging
    readonly property string left: charging ? Logic.fmtDuration(dev.timeToFull) : UPower.onBattery ? Logic.fmtDuration(dev.timeToEmpty) : ""

    tab: "BATTERY // 電池"
    tabRight: UPower.onBattery ? "ON BATTERY" : "PLUGGED IN"
    implicitWidth: 340
    bodyHeight: 124

    Column {
        x: 16; y: 32; width: parent.width - 32; spacing: 6
        Row {
            spacing: 12
            Text { text: menu.pct + "%"; color: menu.pct <= 15 && UPower.onBattery ? Theme.red : Theme.fg
                   font.family: Theme.display; font.pixelSize: 30; font.bold: true }
            Column {
                anchors.verticalCenter: parent.verticalCenter; spacing: 2
                Text { text: Logic.batteryText(menu.dev.state); color: Theme.fg; font.family: Theme.display; font.pixelSize: 12; font.letterSpacing: 1.5 }
                Text { visible: menu.left !== ""; text: menu.left + (menu.charging ? " UNTIL FULL" : " LEFT")
                       color: Theme.dim; font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 1.5 }
            }
        }
        Text {
            visible: !!menu.bat
            text: menu.bat ? "HEALTH " + Math.round(menu.bat.healthPercentage) + "%" : ""
            color: Theme.dim; font.family: Theme.display; font.pixelSize: 11; font.letterSpacing: 1.5; height: 18
        }
        MenuHead { text: "POWER PROFILE" }
        Row {
            spacing: 6
            MenuBtn { label: "SAVER"; on: PowerProfiles.profile === PowerProfile.PowerSaver; onClicked: PowerProfiles.profile = PowerProfile.PowerSaver }
            MenuBtn { label: "BALANCED"; on: PowerProfiles.profile === PowerProfile.Balanced; onClicked: PowerProfiles.profile = PowerProfile.Balanced }
            MenuBtn { visible: PowerProfiles.hasPerformanceProfile; label: "PERFORMANCE"
                      on: PowerProfiles.profile === PowerProfile.Performance; onClicked: PowerProfiles.profile = PowerProfile.Performance }
        }
    }
}
