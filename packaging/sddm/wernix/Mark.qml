// The Wernix mark for the login screen: three hexagon rings that turn around an accent core.
// Same geometry as the shell's WernixMark and assets/logo/wernix-logo.svg, on a 228 x 228 canvas.
import QtQuick
import QtQuick.Shapes

Item {
    id: mark
    property color ring: "#E6EAED"
    property color core: "#9EB9CB"
    property real size: 96
    property bool spinning: true
    width: size; height: size
    readonly property real k: size / 228
    readonly property var rings: [
        [[0, -100], [86.6, -50], [86.6, 50], [0, 100], [-86.6, 50], [-86.6, -50]],
        [[12.16, -68.94], [65.78, -23.94], [53.62, 45], [-12.16, 68.94], [-65.78, 23.94], [-53.62, -45]],
        [[15.05, -41.35], [43.33, -7.64], [28.28, 33.71], [-15.05, 41.35], [-43.33, 7.64], [-28.28, -33.71]]
    ]
    readonly property var coreCorners: [[12, -20.78], [24, 0], [12, 20.78], [-12, 20.78], [-24, 0], [-12, -20.78]]
    readonly property var turn: [26, -18, 12]          // seconds per turn; negative turns backwards
    function pts(list) { return list.concat([list[0]]).map(p => Qt.point((p[0] + 114) * k, (p[1] + 114) * k)); }

    Repeater {
        model: 3
        Item {
            id: r
            required property int index
            anchors.fill: parent
            transformOrigin: Item.Center
            RotationAnimation on rotation {
                from: 0; to: mark.turn[r.index] < 0 ? -360 : 360
                duration: Math.abs(mark.turn[r.index]) * 1000
                loops: Animation.Infinite
                running: mark.spinning
            }
            Shape {
                anchors.fill: parent
                preferredRendererType: Shape.CurveRenderer
                ShapePath {
                    strokeColor: mark.ring; strokeWidth: Math.max(1, 10 * mark.k); fillColor: "transparent"; joinStyle: ShapePath.RoundJoin
                    PathPolyline { path: mark.pts(mark.rings[r.index]) }
                }
            }
        }
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: mark.core; strokeWidth: Math.max(0.5, 2 * mark.k); fillColor: mark.core; joinStyle: ShapePath.RoundJoin
            PathPolyline { path: mark.pts(mark.coreCorners) }
        }
    }
}
