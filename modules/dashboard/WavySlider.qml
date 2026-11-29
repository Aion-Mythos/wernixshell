// A progress bar whose played part is a wave. Read-only: it shows how far through the track you are.
import QtQuick
import qs.services

Canvas {
    id: wave
    property real value: 0                 // 0..1
    height: 20
    onValueChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const mid = height / 2, x = Math.max(0, Math.min(1, value)) * (width - 6);
        ctx.lineCap = "round"; ctx.lineWidth = 4;
        ctx.strokeStyle = Theme.surfaceHigh;                 // the part still to play: a straight line
        ctx.beginPath(); ctx.moveTo(x + 6, mid); ctx.lineTo(width - 2, mid); ctx.stroke();
        ctx.strokeStyle = Theme.accent;                      // the played part: a sine wave
        ctx.beginPath();
        for (let i = 2; i <= x; i++) { const y = mid + Math.sin(i / 5) * 3; if (i === 2) ctx.moveTo(i, y); else ctx.lineTo(i, y); }
        ctx.stroke();
        ctx.fillStyle = Theme.accent;                        // the handle
        ctx.fillRect(x + 1, mid - 9, 4, 18);
    }
    Connections { target: Theme; function onTokensChanged() { wave.requestPaint(); } }
}
