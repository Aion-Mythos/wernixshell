// A progress bar whose played part is a zigzag with cut corners. Click or drag to seek (when `seekable`); `seeked(fraction)` fires when you let go.
import QtQuick
import qs.services

Canvas {
    id: wave
    property real value: 0                 // 0..1
    property bool seekable: false
    signal seeked(real fraction)
    property bool dragging: false
    property real dragValue: 0
    readonly property real shown: dragging ? dragValue : value
    height: 20
    onShownChanged: requestPaint()
    onWidthChanged: requestPaint()
    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const mid = height / 2, x = Math.max(0, Math.min(1, wave.shown)) * (width - 6);
        ctx.lineCap = "butt"; ctx.lineJoin = "miter"; ctx.lineWidth = 4;
        ctx.strokeStyle = Theme.surfaceHigh;                 // the part still to play: a straight line
        ctx.beginPath(); ctx.moveTo(x + 6, mid); ctx.lineTo(width - 2, mid); ctx.stroke();
        ctx.strokeStyle = Theme.accent;                      // the played part: up and down at 45 degrees, with flat tops
        ctx.beginPath();
        for (let i = 2; i <= x; i++) { const y = mid + Math.max(-3, Math.min(3, Math.abs(i % 32 - 16) - 8)); if (i === 2) ctx.moveTo(i, y); else ctx.lineTo(i, y); }
        ctx.stroke();
        ctx.fillStyle = Theme.accent;                        // the handle
        ctx.fillRect(x + 1, mid - 9, 4, 18);
    }
    Connections { target: Theme; function onTokensChanged() { wave.requestPaint(); } }
    MouseArea {
        anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
        enabled: wave.seekable
        cursorShape: wave.seekable ? Qt.PointingHandCursor : Qt.ArrowCursor
        function at(mouse) { return Math.max(0, Math.min(1, (mouse.x - 3) / Math.max(1, wave.width - 6))); }
        onPressed: mouse => { wave.dragging = true; wave.dragValue = at(mouse); }
        onPositionChanged: mouse => { if (pressed) wave.dragValue = at(mouse); }
        onReleased: { wave.seeked(wave.dragValue); wave.dragging = false; }
        onCanceled: wave.dragging = false
    }
}
