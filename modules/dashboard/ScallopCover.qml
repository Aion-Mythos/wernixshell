// Cover art cut to a soft scalloped circle (a circle with gentle bumps), with a placeholder when there is no art.
import QtQuick
import QtQuick.Effects
import qs.components
import qs.services

Item {
    id: cover
    property url source
    property int bumps: 10
    implicitWidth: 180; implicitHeight: 180

    Item {                      // the shape, drawn once, used as the cut-out
        id: mask
        anchors.fill: parent
        visible: false
        layer.enabled: true
        Canvas {
            anchors.fill: parent
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const c = width / 2, base = c * 0.93, amp = c * 0.055;
                ctx.fillStyle = Qt.rgba(0, 0, 0, 1);       // any opaque colour: only the shape matters for the mask
                ctx.beginPath();
                for (let a = 0; a <= 360; a += 2) {
                    const t = a * Math.PI / 180, r = base + amp * Math.sin(cover.bumps * t);
                    if (a === 0) ctx.moveTo(c + r * Math.cos(t), c + r * Math.sin(t)); else ctx.lineTo(c + r * Math.cos(t), c + r * Math.sin(t));
                }
                ctx.closePath(); ctx.fill();
            }
        }
    }
    Image {
        id: art
        anchors.fill: parent
        source: cover.source
        cache: false                 // a cached download shared with the shell before a reload crashes Qt when the player closes
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        visible: status === Image.Ready
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: mask; maskThresholdMin: 0.5; maskSpreadAtMin: 1.0 }
    }
    Icon { anchors.centerIn: parent; text: "music_note"; size: cover.width * 0.3; color: Theme.textDim; visible: art.status !== Image.Ready }
    Rectangle {                 // placeholder shape when there is no art
        anchors.fill: parent; z: -1; visible: art.status !== Image.Ready
        radius: Theme.radius(width / 2); color: Theme.surfaceHigh
    }
}
