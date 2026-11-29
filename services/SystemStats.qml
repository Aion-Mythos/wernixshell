// CPU, memory and disk use for the dashboard. Only read while `active` (the dashboard is open).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property bool active: true         // the bar shows a CPU ring, so this always runs (it is cheap)
    property real cpu: 0               // 0..1
    property real memory: 0            // 0..1
    property real memoryUsedGb: 0
    property real memoryTotalGb: 0
    property real disk: 0              // 0..1, the root filesystem
    property real diskUsedGb: 0
    property real diskTotalGb: 0
    property var cpuHistory: []        // last 40 CPU readings, for the graph
    property real netDown: 0           // bytes per second
    property real netUp: 0
    property real netTotalDown: 0      // bytes since boot
    property real netTotalUp: 0
    property var netHistory: []        // last 40 download readings, for the sparkline
    property string cpuName: ""
    property real cpuTemp: 0           // degrees C, 0 if unknown
    property string uptime: ""
    property var netLast: null         // [rx, tx, time]
    property var last: null            // previous /proc/stat reading: [idle, total]

    function readCpu(text) {
        const f = text.split("\n")[0].trim().split(/\s+/).slice(1).map(Number);   // user nice system idle iowait irq softirq ...
        const idle = f[3] + (f[4] ?? 0), total = f.reduce((a, b) => a + b, 0);
        if (last) { const dt = total - last[1]; if (dt > 0) cpu = 1 - (idle - last[0]) / dt; }
        last = [idle, total];
        cpuHistory = [...cpuHistory, cpu].slice(-40);
    }
    function readNet(text) {
        let rx = 0, tx = 0;
        for (const line of text.split("\n").slice(2)) {
            const m = line.trim().match(/^(\S+):\s*(\d+)(?:\s+\d+){7}\s+(\d+)/);
            if (m && m[1] !== "lo") { rx += +m[2]; tx += +m[3]; }
        }
        const now = Date.now();
        if (netLast) { const dt = (now - netLast[2]) / 1000; if (dt > 0) { netDown = (rx - netLast[0]) / dt; netUp = (tx - netLast[1]) / dt; } }
        netTotalDown = rx; netTotalUp = tx;
        netLast = [rx, tx, now];
        netHistory = [...netHistory, netDown].slice(-40);
    }
    function readUptime(text) {
        const s = Math.floor(parseFloat(text)), d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
        uptime = (d > 0 ? d + "d " : "") + (h > 0 ? h + "h " : "") + m + "m";
    }
    function readMem(text) {
        const m = {};
        for (const line of text.split("\n")) { const p = line.split(/:\s+/); if (p.length === 2) m[p[0]] = parseInt(p[1]); }   // kB
        memoryTotalGb = m.MemTotal / 1048576;
        memoryUsedGb = (m.MemTotal - m.MemAvailable) / 1048576;
        memory = memoryUsedGb / memoryTotalGb;
    }

    FileView { id: stat; path: "/proc/stat"; onLoaded: root.readCpu(text()) }
    FileView { id: cpuinfo; path: "/proc/cpuinfo"; onLoaded: root.cpuName = (text().match(/model name\s*:\s*(.+)/) ?? [])[1] ?? "" }
    Process {
        id: temp
        // The package temperature zone (CPU), in thousandths of a degree.
        command: ["sh", "-c", 'for z in /sys/class/thermal/thermal_zone*; do [ "$(cat $z/type)" = x86_pkg_temp ] && cat $z/temp; done | head -1']
        stdout: StdioCollector { onStreamFinished: root.cpuTemp = (parseInt(text) || 0) / 1000 }
    }
    FileView { id: netdev; path: "/proc/net/dev"; onLoaded: root.readNet(text()) }
    FileView { id: up; path: "/proc/uptime"; onLoaded: root.readUptime(text()) }
    FileView { id: meminfo; path: "/proc/meminfo"; onLoaded: root.readMem(text()) }
    Process {
        id: df
        command: ["df", "-B1", "--output=size,used", "/"]
        stdout: StdioCollector {
            onStreamFinished: {
                const f = text.trim().split("\n")[1]?.trim().split(/\s+/).map(Number);
                if (!f) return;
                root.diskTotalGb = f[0] / 1e9; root.diskUsedGb = f[1] / 1e9; root.disk = f[1] / f[0];
            }
        }
    }
    Timer { interval: 30000; repeat: true; running: root.active; triggeredOnStart: true; onTriggered: df.running = true }   // the disk changes slowly
    Timer {
        interval: 1500; repeat: true; running: root.active; triggeredOnStart: true
        onTriggered: { if (cpuName === "") cpuinfo.reload(); temp.running = true; stat.reload(); meminfo.reload(); netdev.reload(); up.reload(); }
    }
}
