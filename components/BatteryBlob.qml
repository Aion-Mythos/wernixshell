// A battery shown as a soft, wobbly blob (a round shape with gentle bumps) that fills from the bottom like liquid,
// with a wavy surface. Organic instead of a rectangle. `charging` adds a bolt.
import QtQuick
import qs.services

Item {
    id: blob
    property real value: 0                  // 0..1
    property bool charging: false
    property color colour: Theme.accent     // the liquid
    property color track: Qt.alpha(Theme.text, 0.18)
    property color boltColour: Theme.background
    property bool animated: false           // let the surface drift (use on big blobs)
    property real phase: 0
    property real shown: value
    Behavior on shown { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.OutCubic } }
    implicitWidth: 28; implicitHeight: 28
    onShownChanged: canvas.requestPaint()
    onPhaseChanged: canvas.requestPaint()
    onColourChanged: canvas.requestPaint()
    NumberAnimation on phase { from: 0; to: Math.PI * 2; duration: 3200; loops: Animation.Infinite; running: blob.animated }

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const c = width / 2, base = c * 0.9, amp = c * 0.075, bumps = 7;
            const shape = () => {                                   // the blob outline
                ctx.beginPath();
                for (let a = 0; a <= 360; a += 3) {
                    const t = a * Math.PI / 180, r = base + amp * Math.sin(bumps * t + 0.6);
                    const x = c + r * Math.cos(t), y = c + r * Math.sin(t);
                    if (a === 0) ctx.moveTo(x, y); else ctx.lineTo(x, y);
                }
                ctx.closePath();
            };
            shape(); ctx.fillStyle = blob.track; ctx.fill();         // the empty part
            ctx.save(); shape(); ctx.clip();                         // the liquid, kept inside the blob
            const level = height - (height * 0.1 + (height * 0.8) * Math.max(0, Math.min(1, blob.shown)));
            ctx.beginPath(); ctx.moveTo(0, height); ctx.lineTo(0, level);
            for (let x = 0; x <= width; x += 2) ctx.lineTo(x, level + Math.sin(x / width * Math.PI * 3 + blob.phase) * (height * 0.025));
            ctx.lineTo(width, height); ctx.closePath();
            ctx.fillStyle = blob.colour; ctx.fill();
            ctx.restore();
        }
        Connections { target: Theme; function onTokensChanged() { canvas.requestPaint(); } }
    }
    Icon { visible: blob.charging; anchors.centerIn: parent; text: "bolt"; size: blob.width * 0.5; color: blob.boltColour }
}
