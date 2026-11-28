import Quickshell
import Quickshell.Io
import QtQuick
import "../akira"

// Non-visual: removable drives (USB sticks, SD cards, external disks) and their actions, through udisks.
// lsblk runs at start and again 0.5 s after any block-device udev event.
QtObject {
    id: root
    property var list: []

    readonly property Process lsblk: Process {
        running: true
        command: ["lsblk", "-J", "-l", "-b", "-o", "PATH,LABEL,SIZE,FSUSED,MOUNTPOINT,HOTPLUG,RM,TYPE,PKNAME,FSTYPE,MODEL"]
        stdout: StdioCollector { onStreamFinished: root.list = Logic.removableDrives(text) }
    }
    readonly property Timer settle: Timer { interval: 500; onTriggered: root.lsblk.running = true }
    readonly property Process udev: Process {
        running: true
        command: ["udevadm", "monitor", "--udev", "--subsystem-match=block"]
        stdout: SplitParser { onRead: root.settle.restart() }
        onRunningChanged: if (!running) root.settle.restart()
    }

    function run(script, path) {
        Quickshell.execDetached(["sh", "-c", script + "; sleep 0.3", "_", path])
        settle.restart()
    }
    function open(d) {
        run('udisksctl mount -b "$1" >/dev/null 2>&1; xdg-open "$(lsblk -no MOUNTPOINT "$1")"', d.path)
    }
    function terminal(d) {
        run('udisksctl mount -b "$1" >/dev/null 2>&1; kitty --directory "$(lsblk -no MOUNTPOINT "$1")"', d.path)
    }
    function copyPath(d) { if (d.mount) Quickshell.execDetached(["wl-copy", d.mount]) }
    function mount(d) { run('udisksctl mount -b "$1"', d.path) }
    function unmount(d) { run('udisksctl unmount -b "$1"', d.path) }
    // Unmount every mounted filesystem of the disk, then power it off (KDE's "Safely remove").
    function eject(d) {
        // A failed unmount (a file still open on it) must say so too, or the stick gets pulled while mounted
        run('busy() { notify-send -a Devices -i dialog-error "Could not remove" "$1 is busy"; exit 1; }; '
            + 'for p in $(lsblk -lnpo PATH,MOUNTPOINT "$1" | awk \'NF>=2{print $1}\'); do udisksctl unmount -b "$p" || busy "$1"; done; '
            + 'udisksctl power-off -b "$1" && notify-send -a Devices -i drive-removable-media "Safe to remove" "$1" || busy "$1"', d.disk)
    }
}
