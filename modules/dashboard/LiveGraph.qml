// A graph of the last 90 readings on a flat ground. New ones come in from the right. `others` is a second, thinner line on the
// same scale; `ceiling` is the value at the top edge (0: the highest reading). Drawn again only when a reading comes in.
import QtQuick
import qs.services

Canvas {
    id: graph
    property var values: []
    property var others: []
    property real ceiling: 0
    property color ink: Theme.accent
    onValuesChanged: requestPaint()
    onOthersChanged: requestPaint()
    onInkChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        ctx.fillStyle = Qt.alpha(ink, 0.12);
        ctx.fillRect(0, 0, width, height);
        const max = ceiling > 0 ? ceiling : [...values, ...others].reduce((m, v) => Math.max(m, v), 10240), step = width / 89;
        const line = v => {
            ctx.beginPath();
            v.forEach((n, i) => ctx.lineTo((90 - v.length + i) * step, height - 2 - Math.max(0, Math.min(1, n / max)) * (height - 6)));
        };
        if (values.length > 1) {
            line(values);
            ctx.lineTo(width, height); ctx.lineTo((90 - values.length) * step, height); ctx.closePath();
            ctx.fillStyle = Qt.alpha(ink, 0.35); ctx.fill();
            line(values); ctx.strokeStyle = ink; ctx.lineWidth = 2; ctx.stroke();
        }
        if (others.length > 1) { line(others); ctx.strokeStyle = Theme.text; ctx.lineWidth = 1.5; ctx.stroke(); }
    }
}
