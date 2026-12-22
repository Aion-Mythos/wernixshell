// A shape that hangs from the screen edge: two rounded corners towards the desktop, and a small curved join on each side
// where it meets the edge. Drawn for the top edge and turned for the others.
import QtQuick
import QtQuick.Shapes
import qs.services

Shape {
    id: shape
    property real length: 0                 // along the screen edge
    property real depth: 0                  // away from it
    property color fill
    property color rim
    readonly property real join: 10
    readonly property real corner: Math.min(Theme.radius(16), depth - join)
    width: length + join * 2; height: depth
    rotation: Theme.barVertical ? (Theme.barPosition === "left" ? 270 : 90) : Theme.barAtBottom ? 180 : 0
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillColor: shape.fill; strokeColor: shape.rim; strokeWidth: 1
        startX: 0; startY: 0
        PathArc { x: shape.join; y: shape.join; radiusX: shape.join; radiusY: shape.join }
        PathLine { x: shape.join; y: shape.depth - shape.corner }
        PathArc { x: shape.join + shape.corner; y: shape.depth; radiusX: shape.corner; radiusY: shape.corner; direction: PathArc.Counterclockwise }
        PathLine { x: shape.width - shape.join - shape.corner; y: shape.depth }
        PathArc { x: shape.width - shape.join; y: shape.depth - shape.corner; radiusX: shape.corner; radiusY: shape.corner; direction: PathArc.Counterclockwise }
        PathLine { x: shape.width - shape.join; y: shape.join }
        PathArc { x: shape.width; y: 0; radiusX: shape.join; radiusY: shape.join }
    }
}
