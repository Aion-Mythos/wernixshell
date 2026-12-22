// A shape that hangs from the screen edge: two rounded corners towards the desktop, and a small curved join on each side
// where it meets the edge. At the first or last end of the edge it fills the screen's corner instead. Drawn for the top
// edge and turned for the others.
import QtQuick
import QtQuick.Shapes
import qs.services

Shape {
    id: shape
    property real length: 0                 // along the screen edge
    property real depth: 0                  // away from it
    property bool first: false              // fills the corner at the left (or top) end of the edge
    property bool last: false               // the same at the right (or bottom) end
    readonly property real join: 10
    readonly property real corner: Math.min(Theme.radius(16), depth - join)
    readonly property bool turned: rotation > 90           // drawn right to left, so the two ends swap
    readonly property real joinA: (turned ? last : first) ? 0 : join
    readonly property real joinB: (turned ? first : last) ? 0 : join
    readonly property real cornerA: joinA === 0 ? 0 : corner
    readonly property real cornerB: joinB === 0 ? 0 : corner
    width: length + join * 2; height: depth
    rotation: Theme.barVertical ? (Theme.barPosition === "left" ? 270 : 90) : Theme.barAtBottom ? 180 : 0
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
        fillColor: Theme.panel; strokeColor: "transparent"
        startX: 0; startY: 0
        PathArc { x: shape.joinA; y: shape.joinA; radiusX: shape.join; radiusY: shape.join }
        PathLine { x: shape.joinA; y: shape.depth - shape.cornerA }
        PathArc { x: shape.joinA + shape.cornerA; y: shape.depth; radiusX: shape.corner; radiusY: shape.corner; direction: PathArc.Counterclockwise }
        PathLine { x: shape.width - shape.joinB - shape.cornerB; y: shape.depth }
        PathArc { x: shape.width - shape.joinB; y: shape.depth - shape.cornerB; radiusX: shape.corner; radiusY: shape.corner; direction: PathArc.Counterclockwise }
        PathLine { x: shape.width - shape.joinB; y: shape.joinB }
        PathArc { x: shape.width; y: 0; radiusX: shape.join; radiusY: shape.join }
    }
}
