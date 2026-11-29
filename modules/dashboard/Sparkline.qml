// A small filled line graph of recent values (for network speed).
import QtQuick
import qs.services

Canvas {
    id: spark
    property var values: []
    onValuesChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const v = values, n = v.length;
        if (n < 2) return;
        const max = Math.max(1024, ...v), step = width / 39, off = 40 - n;
        const y = i => height - 2 - (v[i] / max) * (height - 6);
        ctx.beginPath(); ctx.moveTo(off * step, height);
        for (let i = 0; i < n; i++) ctx.lineTo((off + i) * step, y(i));
        ctx.lineTo((off + n - 1) * step, height); ctx.closePath();
        ctx.fillStyle = Qt.alpha(Theme.accent, 0.25); ctx.fill();
        ctx.beginPath();
        for (let i = 0; i < n; i++) { if (i === 0) ctx.moveTo(off * step, y(i)); else ctx.lineTo((off + i) * step, y(i)); }
        ctx.strokeStyle = Theme.accent; ctx.lineWidth = 2; ctx.stroke();
    }
    Connections { target: Theme; function onTokensChanged() { spark.requestPaint(); } }
}
