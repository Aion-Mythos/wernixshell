// The Wernix OS mark: three nested hexagons (twisting inward) around a solid hexagon core. Drawn as shapes, so it
// takes the theme: the rings follow `ring` (the text colour by default) and the core follows `core` (the accent).
// The geometry is the one in assets/logo/wernix-logo.svg, on a 228 x 228 canvas.
import QtQuick
import QtQuick.Shapes
import qs.services

Item {
    id: mark
    property color ring: Theme.text
    property color core: Theme.accent
    property real size: 32
    property bool core_only: false          // draw just the core (a tiny size)
    width: size; height: size

    readonly property real k: size / 228
    // The four hexagons, as [x, y] corners around the centre (0, 0), copied from the logo file.
    readonly property var rings: [
        [[0, -100], [86.6, -50], [86.6, 50], [0, 100], [-86.6, 50], [-86.6, -50]],
        [[12.16, -68.94], [65.78, -23.94], [53.62, 45], [-12.16, 68.94], [-65.78, 23.94], [-53.62, -45]],
        [[15.05, -41.35], [43.33, -7.64], [28.28, 33.71], [-15.05, 41.35], [-43.33, 7.64], [-28.28, -33.71]]
    ]
    readonly property var coreCorners: [[12, -20.78], [24, 0], [12, 20.78], [-12, 20.78], [-24, 0], [-12, -20.78]]
    function pts(list) { return list.concat([list[0]]).map(p => Qt.point((p[0] + 114) * k, (p[1] + 114) * k)); }

    // `spinning`: the rings turn slowly, each at its own speed and the middle one the other way. Turn it off and they
    // stop where they are (the animation is paused, not reset).
    property bool spinning: false
    readonly property var turnSeconds: [26, -18, 12]      // seconds per turn for rings 1..3; negative turns backwards

    Repeater {
        model: mark.core_only ? [] : 3
        Item {
            id: ringItem
            required property int index
            anchors.fill: parent
            transformOrigin: Item.Center
            RotationAnimation on rotation {
                from: 0; to: mark.turnSeconds[ringItem.index] < 0 ? -360 : 360
                duration: Math.abs(mark.turnSeconds[ringItem.index]) * 1000
                loops: Animation.Infinite
                id: turn
                running: true
                direction: RotationAnimation.Numerical
                // Paused rather than stopped, so the rings resume from where they were. (`paused` can only be set
                // once the animation runs, so it is set here and when `spinning` changes.)
                Component.onCompleted: paused = !mark.spinning
            }
            Connections { target: mark; function onSpinningChanged() { turn.paused = !mark.spinning; } }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                antialiasing: true
                ShapePath {
                    strokeColor: mark.ring; strokeWidth: Math.max(1, 10 * mark.k); fillColor: "transparent"; joinStyle: ShapePath.RoundJoin
                    PathPolyline { path: mark.pts(mark.rings[ringItem.index]) }
                }
            }
        }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        antialiasing: true
        ShapePath {
            strokeColor: mark.core; strokeWidth: Math.max(0.5, 2 * mark.k); fillColor: mark.core; joinStyle: ShapePath.RoundJoin
            PathPolyline { path: mark.pts(mark.coreCorners) }
        }
    }
}
