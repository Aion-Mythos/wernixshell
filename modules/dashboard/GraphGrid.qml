// Memory, network, disk and temperature, each with a live graph of the last minutes.
import QtQuick
import qs.config
import qs.services

Grid {
    id: grid
    property int gap: 28
    property int across: 2
    readonly property var past: SystemStats.history
    readonly property real cellWidth: (width - gap * (across - 1)) / across
    readonly property real cellHeight: (height - gap * (4 / across - 1)) / (4 / across)
    readonly property bool bin: Settings.region.dataUnits !== "decimal"
    // A speed as [number, unit], in the unit chosen in Settings > Language & region (binary: KiB, MiB; decimal: kB, MB).
    function rate(b) {
        const units = bin ? ["B", "KiB", "MiB", "GiB"] : ["B", "kB", "MB", "GB"], k = bin ? 1024 : 1000;
        let i = 0; while (b >= k && i < units.length - 1) { b /= k; i++; }
        return [i > 1 && b < 100 ? b.toFixed(1) : String(Math.round(b)), units[i] + "/s"];
    }
    columns: across; spacing: gap

    GraphRow {
        width: grid.cellWidth; height: grid.cellHeight; name: "Memory"; value: Math.round(SystemStats.memory * 100); unit: "%"; high: SystemStats.memory > 0.9
        detail: SystemStats.memoryUsedGb.toFixed(1) + " of " + SystemStats.memoryTotalGb.toFixed(1) + " GB"
        values: grid.past.memory ?? []; ceiling: 1
    }
    GraphRow {
        readonly property var down: grid.rate(SystemStats.netDown)
        width: grid.cellWidth; height: grid.cellHeight; name: "Network"; value: down[0]; unit: down[1]
        detail: "Coming in, " + grid.rate(SystemStats.netUp).join(" ") + " going out"
        values: grid.past.netDown ?? []; others: grid.past.netUp ?? []
    }
    GraphRow {
        readonly property var reading: grid.rate(SystemStats.diskReadRate)
        width: grid.cellWidth; height: grid.cellHeight; name: "Disk"; value: reading[0]; unit: reading[1]; high: SystemStats.disk > 0.9
        detail: Math.round(SystemStats.disk * 100) + "% of " + Math.round(SystemStats.diskTotalGb) + " GB full, writing " + grid.rate(SystemStats.diskWriteRate).join(" ")
        values: grid.past.diskRead ?? []; others: grid.past.diskWrite ?? []
    }
    GraphRow {
        width: grid.cellWidth; height: grid.cellHeight; name: "Temperature"; high: SystemStats.cpuTemp > 90
        value: SystemStats.cpuTemp > 0 ? Math.round(SystemStats.cpuTemp) : "?"; unit: "°C"
        detail: [SystemStats.cpuTemp > 0 ? "Processor" : "No sensor found", SystemStats.gpu >= 0 && "graphics " + Math.round(SystemStats.gpu * 100) + "% busy",
                 SystemStats.fans.length > 0 && "fans at " + SystemStats.fans.join(" and ") + " rpm"].filter(x => x).join(", ")
        values: grid.past.temperature ?? []; ceiling: 100
    }
}
