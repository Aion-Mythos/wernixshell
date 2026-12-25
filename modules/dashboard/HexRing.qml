// An outline that runs round a hexagon from the top, as far as `value` (0 to 1).
import QtQuick
import QtQuick.Shapes
import qs.services

Shape {
    id: ring
    property real size: 100
    property real value: 0
    property real lineWidth: 6
    width: size * 0.866; height: size
    preferredRendererType: Shape.CurveRenderer
    function corner(i) { const a = (-90 + 60 * i) * Math.PI / 180; return Qt.point(width / 2 + size / 2 * Math.cos(a), height / 2 + size / 2 * Math.sin(a)); }
    ShapePath {
        fillColor: "transparent"; strokeColor: Theme.accent; strokeWidth: ring.lineWidth; joinStyle: ShapePath.MiterJoin
        PathPolyline {
            path: {
                const at = Math.max(0.001, Math.min(1, ring.value)) * 6, whole = Math.floor(at), out = [];
                for (let i = 0; i <= whole; i++) out.push(ring.corner(i));
                const a = ring.corner(whole), b = ring.corner(whole + 1), rest = at - whole;
                if (rest > 0) out.push(Qt.point(a.x + (b.x - a.x) * rest, a.y + (b.y - a.y) * rest));
                return out;
            }
        }
    }
}
