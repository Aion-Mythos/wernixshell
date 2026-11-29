// A circular gauge: a 270-degree track with the value drawn over it, an icon in the middle and a label below.
import QtQuick
import qs.components
import qs.services

Item {
    id: ring
    property real value: 0                 // 0..1
    property string icon
    property string text                   // shown under the icon, e.g. "42%"
    property real thickness: 8
    property string textFont: Theme.fontData
    property color track: Theme.surfaceHigh
    property color colour: Theme.accent     // the filled part (the warning colour takes over above 90%)
    property real shown: value             // animated copy of value
    Behavior on shown { NumberAnimation { duration: Theme.dur(400); easing.type: Easing.OutCubic } }
    implicitWidth: 88; implicitHeight: 88
    onShownChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const c = width / 2, r = c - ring.thickness / 2, start = Math.PI * 0.75, sweep = Math.PI * 1.5;
            ctx.lineWidth = ring.thickness; ctx.lineCap = "round";
            ctx.strokeStyle = ring.track;
            ctx.beginPath(); ctx.arc(c, c, r, start, start + sweep); ctx.stroke();
            if (ring.shown > 0.005) {
                ctx.strokeStyle = ring.shown > 0.9 ? Theme.error : ring.colour;
                ctx.beginPath(); ctx.arc(c, c, r, start, start + sweep * Math.min(1, ring.shown)); ctx.stroke();
            }
        }
        Connections { target: Theme; function onTokensChanged() { canvas.requestPaint(); } }   // repaint when the theme changes
    }
    Icon { anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: ring.text !== "" ? -8 : 0 }
           text: ring.icon; size: ring.width * 0.26; color: ring.colour }
    Label { visible: ring.text !== ""; anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: ring.width * 0.2 }
            text: ring.text; font.pixelSize: Math.max(10, ring.width * 0.15); font.family: ring.textFont; color: Theme.textDim }
}
