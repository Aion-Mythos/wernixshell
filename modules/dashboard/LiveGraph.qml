// A graph of the last five minutes; new readings come in from the right. `others` is a second, thinner line on the same scale;
// `ceiling` is the value at the top edge (0: the highest reading). Point at it to read a moment: `write` makes a value into text.
import QtQuick
import qs.components
import qs.services

Item {
    id: graph
    property var times: []                   // when each reading was taken, in milliseconds
    property var values: []
    property var others: []
    property real ceiling: 0
    property var write: v => String(Math.round(v))
    readonly property real span: 300000
    readonly property real peak: ceiling > 0 ? ceiling : [...values, ...others].reduce((m, v) => Math.max(m, v), 10240) * 1.1
    readonly property real end: times[times.length - 1] ?? 0
    function across(i) { return width - 6 - (end - times[i]) / span * (width - 6); }
    function up(v) { return height - 2 - Math.max(0, Math.min(1, v / peak)) * (height - 10); }
    // The reading nearest to the pointer, or -1.
    readonly property int near: {
        if (!over.hovered || times.length < 2) return -1;
        let best = 0;
        for (let i = 1; i < times.length; i++) if (Math.abs(across(i) - over.point.position.x) < Math.abs(across(best) - over.point.position.x)) best = i;
        return best;
    }

    Canvas {
        id: paper
        anchors.fill: parent
        readonly property var again: [graph.values, graph.peak, width, height, Theme.accent, Theme.text]
        onAgainChanged: requestPaint()
        // The line through the readings, rounded between them. A gap, when the computer slept, stays open.
        function pieces(v) {
            const out = [];
            for (let i = 0; i < v.length; i++) {
                const x = graph.across(i);
                if (i === 0 || graph.times[i] - graph.times[i - 1] > 45000) out.push([]);
                out[out.length - 1].push([x, graph.up(v[i])]);
            }
            return out.filter(p => p.length > 1 && p[p.length - 1][0] > 0);
        }
        function trace(ctx, p) {
            ctx.beginPath(); ctx.moveTo(p[0][0], p[0][1]);
            for (let i = 1; i < p.length - 1; i++) ctx.quadraticCurveTo(p[i][0], p[i][1], (p[i][0] + p[i + 1][0]) / 2, (p[i][1] + p[i + 1][1]) / 2);
            ctx.lineTo(p[p.length - 1][0], p[p.length - 1][1]);
        }
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            ctx.strokeStyle = Qt.alpha(Theme.text, 0.12); ctx.lineWidth = 1;
            for (const part of [0, 0.5, 1]) { const y = Math.round(graph.up(graph.peak * part)) + 0.5; ctx.beginPath(); ctx.moveTo(0, y); ctx.lineTo(width, y); ctx.stroke(); }
            const shade = ctx.createLinearGradient(0, 0, 0, height);
            shade.addColorStop(0, Qt.alpha(Theme.accent, 0.5)); shade.addColorStop(1, Qt.alpha(Theme.accent, 0.04));
            for (const p of pieces(graph.values)) {
                trace(ctx, p); ctx.lineTo(p[p.length - 1][0], height - 2); ctx.lineTo(p[0][0], height - 2); ctx.closePath(); ctx.fillStyle = shade; ctx.fill();
                trace(ctx, p); ctx.strokeStyle = Theme.accent; ctx.lineWidth = 2; ctx.stroke();
            }
            for (const p of pieces(graph.others)) { trace(ctx, p); ctx.strokeStyle = Theme.text; ctx.lineWidth = 1.5; ctx.stroke(); }
        }
    }
    Rectangle { visible: graph.near >= 0; x: graph.near >= 0 ? graph.across(graph.near) : 0; width: 1; height: parent.height; color: Theme.textDim }
    Hex {      // the newest reading, or the one pointed at
        readonly property int at: graph.near >= 0 ? graph.near : graph.values.length - 1
        visible: graph.values.length > 1; size: 10; fill: Theme.accent
        x: visible ? graph.across(at) - width / 2 : 0; y: visible ? graph.up(graph.values[at]) - height / 2 : 0
    }
    CutShape {
        visible: graph.near >= 0
        width: said.implicitWidth + 20; height: 26; topRight: 8; bottomLeft: 8; fill: Theme.accent
        x: graph.near >= 0 ? Math.max(0, Math.min(graph.width - width, graph.across(graph.near) - width / 2)) : 0; y: 2
        Label {
            id: said
            anchors.centerIn: parent; font.pixelSize: 12; color: Theme.textOnAccent
            text: {
                if (graph.near < 0) return "";
                const ago = Math.round((graph.end - graph.times[graph.near]) / 1000), when = ago < 2 ? "now" : ago < 60 ? ago + " s ago" : Math.floor(ago / 60) + " min " + ago % 60 + " s ago";
                return graph.write(graph.values[graph.near]) + (graph.others.length > 0 ? " / " + graph.write(graph.others[graph.near]) : "") + ", " + when;
            }
        }
    }
    HoverHandler { id: over }
}
