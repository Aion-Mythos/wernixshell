// A hexagon with a point at the top, the shape of the Wernix mark. `size` is its height. Used for the lock screen's
// password characters and as the avatar's frame and mask.
import QtQuick
import QtQuick.Shapes
import qs.services

Shape {
    id: hex
    property real size: 16
    property color fill: Theme.text
    property color line: "transparent"
    property real lineWidth: 0
    width: size * 0.866 + lineWidth; height: size + lineWidth
    preferredRendererType: Shape.CurveRenderer
    function corner(i) { const a = (-90 + 60 * i) * Math.PI / 180; return Qt.point(width / 2 + size / 2 * Math.cos(a), height / 2 + size / 2 * Math.sin(a)); }
    ShapePath {
        fillColor: hex.fill; strokeColor: hex.line; strokeWidth: hex.lineWidth; joinStyle: ShapePath.RoundJoin
        PathPolyline { path: [hex.corner(0), hex.corner(1), hex.corner(2), hex.corner(3), hex.corner(4), hex.corner(5), hex.corner(0)] }
    }
}
