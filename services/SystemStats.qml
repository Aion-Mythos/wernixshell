// CPU, memory and disk use for the dashboard, Settings > About and the bar. Only read while one of them shows them (`active`).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config
import "../utils/Stats.js" as Stats

Singleton {
    id: root
    // Worked out from what is open instead of counted, so it can never get stuck on. Settings keeps its page loaded after
    // closing, so the page alone is not enough.
    readonly property bool active: DashboardState.showing || Settings.bar.stats || (SettingsState.open && SettingsState.query === ""
        && SettingsState.subPages.length === 0 && SettingsIndex.pages[SettingsState.page]?.file === "About")
    // Start afresh after a pause: a rate over the whole pause means nothing, and the graphs would hide the gap.
    onActiveChanged: if (active) { last = null; netLast = null; diskLast = null; gpuLast = null; coresLast = []; cpuHistory = []; netHistory = []; history = ({}); }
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

    // The last 90 readings of each, oldest first: 0..1, bytes per second, degrees.
    property var history: ({})         // cpu, memory, netDown, netUp, diskRead, diskWrite, temperature
    property var cores: []             // how busy each core is, 0..1
    property var coresLast: []
    property real diskReadRate: 0      // bytes per second
    property real diskWriteRate: 0
    property var diskLast: null        // [read, written, time]
    property real gpu: -1              // 0..1, or -1 when unknown. Intel: how much of the time it did not sleep
    property var gpuLast: null         // [milliseconds asleep, time]
    property int cpuMhz: 0
    property string load: ""           // the load averages of 1, 5 and 15 minutes
    property var fans: []              // turns per minute
    readonly property real watts: UPower.onBattery === true ? UPower.displayDevice?.changeRate ?? 0 : 0

    function readDisk(text) {
        const [read, written] = Stats.disks(text), now = Date.now(), dt = diskLast ? (now - diskLast[2]) / 1000 : 0;
        if (diskLast && dt < 0.1) return;
        if (dt > 0) { diskReadRate = (read - diskLast[0]) / dt; diskWriteRate = (written - diskLast[1]) / dt; }
        diskLast = [read, written, now];
    }
    function readGpu(text) {
        const asleep = parseInt(text), now = Date.now();
        if (isNaN(asleep) || (gpuLast && now - gpuLast[1] < 100)) return;
        if (gpuLast) gpu = Math.max(0, Math.min(1, 1 - (asleep - gpuLast[0]) / (now - gpuLast[1])));
        gpuLast = [asleep, now];
    }
    function readCpu(text) {
        const f = text.split("\n")[0].trim().split(/\s+/).slice(1).map(Number);   // user nice system idle iowait irq softirq ...
        const idle = f[3] + (f[4] ?? 0), total = f.reduce((a, b) => a + b, 0);
        const dt = last ? total - last[1] : 0;
        if (last && dt < 10) return;               // hundredths of a second: two reads at almost the same moment (at start) say nothing
        if (dt > 0) { cpu = 1 - (idle - last[0]) / dt; cpuHistory = [...cpuHistory, cpu].slice(-40); }
        last = [idle, total];
        const now = Stats.cores(text);
        cores = Stats.busy(coresLast, now); coresLast = now;
    }
    function readNet(text) {
        let rx = 0, tx = 0;
        for (const line of text.split("\n").slice(2)) {
            const m = line.trim().match(/^(\S+):\s*(\d+)(?:\s+\d+){7}\s+(\d+)/);
            if (m && m[1] !== "lo") { rx += +m[2]; tx += +m[3]; }
        }
        const now = Date.now();
        const dt = netLast ? (now - netLast[2]) / 1000 : 0;
        if (netLast && dt < 0.1) return;           // too close together, as in readCpu
        if (dt > 0) { netDown = (rx - netLast[0]) / dt; netUp = (tx - netLast[1]) / dt; netHistory = [...netHistory, netDown].slice(-40); }
        netTotalDown = rx; netTotalUp = tx;
        netLast = [rx, tx, now];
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
    FileView { id: cpuinfo; path: "/proc/cpuinfo"; onLoaded: { root.cpuName = (text().match(/model name\s*:\s*(.+)/) ?? [])[1] ?? ""; root.cpuMhz = Stats.mhz(text()); } }
    Process {
        running: true                    // once: which thermal zone is the CPU package (none on some machines)
        command: ["sh", "-c", "grep -lx x86_pkg_temp /sys/class/thermal/thermal_zone*/type | head -1"]
        stdout: StdioCollector { onStreamFinished: temp.path = text.trim().replace(/type$/, "temp") }
    }
    FileView { id: temp; onLoaded: root.cpuTemp = (parseInt(text()) || 0) / 1000 }     // thousandths of a degree
    Process {
        running: true                    // once: where the fans and an Intel graphics chip report, on machines that have them
        command: ["sh", "-c", "ls /sys/class/hwmon/*/fan*_input 2>/dev/null; echo --; ls /sys/class/drm/card*/gt/gt0/rc6_residency_ms 2>/dev/null | head -1"]
        stdout: StdioCollector { onStreamFinished: { const [fans, gpu] = text.split("--\n"); fanFiles.model = (fans ?? "").split("\n").filter(f => f.startsWith("/")); sleepy.path = (gpu ?? "").trim(); } }
    }
    Instantiator { id: fanFiles; model: []; FileView { required property string modelData; path: modelData } }
    FileView { id: sleepy; onLoaded: root.readGpu(text()) }
    FileView { id: diskstats; path: "/proc/diskstats"; onLoaded: root.readDisk(text()) }
    FileView { id: loadavg; path: "/proc/loadavg"; onLoaded: root.load = text().split(" ").slice(0, 3).join("  ") }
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
        onTriggered: {
            cpuinfo.reload(); temp.reload(); stat.reload(); meminfo.reload(); netdev.reload(); up.reload(); diskstats.reload(); loadavg.reload();
            if (sleepy.path != "") sleepy.reload();
            const fans = [];
            for (let i = 0; i < fanFiles.count; i++) { const f = fanFiles.objectAt(i); f.reload(); fans.push(parseInt(f.text()) || 0); }
            root.fans = fans;
            if (root.last && root.netLast) sample.restart();
        }
    }
    // One point for the graphs, when the files above have been read.
    Timer {
        id: sample; interval: 120
        onTriggered: root.history = Stats.push(root.history, { cpu: root.cpu, memory: root.memory, netDown: root.netDown, netUp: root.netUp,
            diskRead: root.diskReadRate, diskWrite: root.diskWriteRate, temperature: root.cpuTemp }, 90)
    }
    // A rate needs two readings: take the second one early, so the first numbers do not wait for the timer above.
    Timer { interval: 250; running: root.active; onTriggered: { stat.reload(); netdev.reload(); diskstats.reload(); } }
}
