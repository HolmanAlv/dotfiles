import Quickshell.Io
import QtQuick
import "../akira"

// Non-visual: CPU / RAM / GPU readings, shared by the three SensorItems.
QtObject {
    id: root
    property real cpu: 0
    property var mem: Logic.memInfo("")
    property var gpu: null

    property string prevStat: ""
    readonly property FileView stat: FileView {
        path: "/proc/stat"
        onLoaded: {
            const line = text().split("\n")[0]
            if (root.prevStat) root.cpu = Logic.cpuPercent(root.prevStat, line)
            root.prevStat = line
        }
    }
    readonly property FileView meminfo: FileView {
        path: "/proc/meminfo"
        onLoaded: root.mem = Logic.memInfo(text())
    }
    readonly property Timer poll: Timer {
        interval: 2000; running: true; repeat: true; triggeredOnStart: true
        onTriggered: { root.stat.reload(); root.meminfo.reload() }
    }

    // One long-running nvidia-smi (-l 2); after it exits retry every 30 s, never in a tight loop.
    readonly property Process smi: Process {
        running: true
        command: ["nvidia-smi", "--query-gpu=temperature.gpu,memory.used,memory.total",
                  "--format=csv,noheader,nounits", "-l", "2"]
        stdout: SplitParser { onRead: data => root.gpu = Logic.parseGpu(data) }
        onRunningChanged: if (!running) { root.gpu = null; retry.restart() }  // also fires when the binary is missing (no exited signal then)
    }
    readonly property Timer retry: Timer {
        interval: 30000
        onTriggered: root.smi.running = true
    }
}
