// A flat surface with cut corners, like the corners of the Wernix hexagon. Give each corner that should be cut its size;
// 0 leaves it square. Every panel, popup and block of the shell is one of these.
import QtQuick
import QtQuick.Shapes
import qs.services

Shape {
    id: shape
    property color fill: Theme.background
    property color line: Qt.colorEqual(fill, Theme.panel) ? Theme.edge : "transparent"      // panels get a lit rim
    property real lineWidth: 1
    property real topLeft: 0
    property real topRight: 0
    property real bottomRight: 0
    property real bottomLeft: 0
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillColor: shape.fill; strokeColor: shape.line; strokeWidth: shape.lineWidth; joinStyle: ShapePath.MiterJoin
        PathPolyline {
            path: {
                const o = shape.line.a > 0 ? shape.lineWidth / 2 : 0, w = shape.width - o, h = shape.height - o;    // keep the line inside
                return [Qt.point(o, o + shape.topLeft), Qt.point(o + shape.topLeft, o), Qt.point(w - shape.topRight, o), Qt.point(w, o + shape.topRight),
                        Qt.point(w, h - shape.bottomRight), Qt.point(w - shape.bottomRight, h), Qt.point(o + shape.bottomLeft, h), Qt.point(o, h - shape.bottomLeft),
                        Qt.point(o, o + shape.topLeft)];
            }
        }
    }
}
