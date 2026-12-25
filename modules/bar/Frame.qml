// The frame style: a thin border in the accent colour around the rest of the screen, with cut corners, so the rail and
// the border are one shape. It lies in the gaps around the windows and lets every click through.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Wayland
import qs.services

PanelWindow {
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "wernixshell-frame"
    mask: Region {}
    color: "transparent"
    Shape {
        id: shape
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        readonly property int thin: 5
        readonly property int cut: 22
        readonly property int l: Theme.barLeft || thin
        readonly property int t: Theme.barTop || thin
        readonly property int r: width - (Theme.barRight || thin)
        readonly property int b: height - (Theme.barBottom || thin)
        ShapePath {
            fillColor: Theme.barFill; strokeWidth: -1; fillRule: ShapePath.OddEvenFill
            PathMultiline {
                paths: [[Qt.point(0, 0), Qt.point(shape.width, 0), Qt.point(shape.width, shape.height), Qt.point(0, shape.height), Qt.point(0, 0)],
                    [Qt.point(shape.l + shape.cut, shape.t), Qt.point(shape.r - shape.cut, shape.t), Qt.point(shape.r, shape.t + shape.cut), Qt.point(shape.r, shape.b - shape.cut),
                     Qt.point(shape.r - shape.cut, shape.b), Qt.point(shape.l + shape.cut, shape.b), Qt.point(shape.l, shape.b - shape.cut), Qt.point(shape.l, shape.t + shape.cut), Qt.point(shape.l + shape.cut, shape.t)]]
            }
        }
    }
}
