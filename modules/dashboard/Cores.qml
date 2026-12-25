// The processor's cores as a honeycomb: a cell fills up as its core gets busier. For use on the accent colour.
import QtQuick
import qs.components
import qs.services

Item {
    id: comb
    readonly property int count: SystemStats.cores.length
    // The number of columns that gives the largest cells in this space.
    readonly property var fit: {
        let best = { columns: 1, size: 0 };
        for (let c = 1; c <= count; c++) {
            const size = Math.min(width / ((count > c ? c + 0.5 : c) * 0.866), height / (0.75 * (Math.ceil(count / c) - 1) + 1), 120);
            if (size > best.size) best = { columns: c, size };
        }
        return best;
    }
    readonly property int levels: Math.ceil(count / fit.columns)
    readonly property real high: fit.size * (0.75 * (levels - 1) + 1)
    readonly property real wide: fit.size * 0.866 * (levels > 1 ? fit.columns + 0.5 : fit.columns)
    Repeater {
        model: comb.count
        HexGauge {
            required property int index
            readonly property int level: Math.floor(index / comb.fit.columns)
            x: comb.width - comb.wide + (index % comb.fit.columns + (level % 2) / 2) * comb.fit.size * 0.866
            y: (comb.height - comb.high) / 2 + level * comb.fit.size * 0.75
            size: comb.fit.size - 5; value: SystemStats.cores[index] ?? 0
            track: Qt.alpha(Theme.textOnAccent, 0.18); colour: Theme.textOnAccent
        }
    }
}
