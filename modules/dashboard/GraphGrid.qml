// The computer in graphs of the last five minutes: the processor, wide, with a hexagon for each core that fills up as it gets
// busier; under it memory, network, disk and temperature.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    id: grid
    readonly property var past: SystemStats.history
    readonly property real gap: height > 700 ? 32 : 20
    readonly property real cellWidth: (width - gap) / 2
    readonly property real cellHeight: (height - wide.height - 24 - gap * 2) / 2
    readonly property bool bin: Settings.region.dataUnits !== "decimal"
    // A speed as [number, unit], in the unit chosen in Settings > Language & region (binary: KiB, MiB; decimal: kB, MB).
    function rate(b) {
        const units = bin ? ["B", "KiB", "MiB", "GiB"] : ["B", "kB", "MB", "GB"], k = bin ? 1024 : 1000;
        let i = 0; while (b >= k && i < units.length - 1) { b /= k; i++; }
        return [i > 1 && b < 100 ? b.toFixed(1) : String(Math.round(b)), units[i] + "/s"];
    }
    function speed(b) { return rate(b).join(" "); }
    function percent(v) { return Math.round(v * 100) + "%"; }

    GraphRow {
        id: wide
        width: parent.width; height: Math.round(parent.height * 0.38); name: "Processor"; value: Math.round(SystemStats.cpu * 100); unit: "%"; high: SystemStats.cpu > 0.9
        detail: [SystemStats.cpuMhz > 0 && (SystemStats.cpuMhz / 1000).toFixed(1) + " GHz", SystemStats.gpu >= 0 && "graphics " + grid.percent(SystemStats.gpu) + " busy"].filter(x => x).join(", ")
        values: grid.past.cpu ?? []; ceiling: 1; write: grid.percent
        Row {
            anchors.right: parent.right
            y: 32; spacing: 4
            readonly property real cell: Math.min(36, (wide.width - 150) / Math.max(1, cores.count) / 0.866 - 5)
            Repeater { id: cores; model: SystemStats.cores.length; HexGauge { required property int index; size: parent.cell; value: SystemStats.cores[index] ?? 0 } }
        }
    }
    Label { y: wide.height + 4; text: "5 minutes ago"; font.pixelSize: 11; color: Theme.textDim }
    Label { anchors.right: parent.right; y: wide.height + 4; text: "Now"; font.pixelSize: 11; color: Theme.textDim }
    Grid {
        y: wide.height + 24 + grid.gap
        columns: 2; spacing: grid.gap
        GraphRow {
            width: grid.cellWidth; height: grid.cellHeight; name: "Memory"; value: Math.round(SystemStats.memory * 100); unit: "%"; high: SystemStats.memory > 0.9
            detail: SystemStats.memoryUsedGb.toFixed(1) + " of " + SystemStats.memoryTotalGb.toFixed(1) + " GB"
            values: grid.past.memory ?? []; ceiling: 1; write: grid.percent
        }
        GraphRow {
            width: grid.cellWidth; height: grid.cellHeight; name: "Temperature"; high: SystemStats.cpuTemp > 90
            value: SystemStats.cpuTemp > 0 ? Math.round(SystemStats.cpuTemp) : "?"; unit: "°C"
            detail: SystemStats.cpuTemp <= 0 ? "No sensor found" : SystemStats.fans.length > 0 ? "Fans at " + SystemStats.fans.join(" and ") + " rpm" : ""
            values: grid.past.temperature ?? []; ceiling: 100; write: v => Math.round(v) + "°C"
        }
        GraphRow {
            readonly property var down: grid.rate(SystemStats.netDown)
            width: grid.cellWidth; height: grid.cellHeight; name: "Network"; value: down[0]; unit: down[1]
            names: ["In", "Out"]; second: grid.speed(SystemStats.netUp); write: grid.speed
            values: grid.past.netDown ?? []; others: grid.past.netUp ?? []
        }
        GraphRow {
            readonly property var reading: grid.rate(SystemStats.diskReadRate)
            width: grid.cellWidth; height: grid.cellHeight; name: "Disk"; value: reading[0]; unit: reading[1]; high: SystemStats.disk > 0.9
            detail: Math.round(SystemStats.disk * 100) + "% of " + Math.round(SystemStats.diskTotalGb) + " GB full"
            names: ["Read", "Write"]; second: grid.speed(SystemStats.diskWriteRate); write: grid.speed
            values: grid.past.diskRead ?? []; others: grid.past.diskWrite ?? []
        }
    }
}
