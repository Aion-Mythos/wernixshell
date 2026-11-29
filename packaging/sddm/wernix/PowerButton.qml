// A square tile with a drawn power or restart symbol (no icon font needed). Dimmed when the action is not allowed.
import QtQuick
import QtQuick.Shapes

Rectangle {
    id: btn
    property string kind: "power"           // "power" | "reboot"
    property bool allowed: true
    property color ink: "#F2F0EC"
    property color accent: "#63A19C"
    signal clicked()
    radius: width * 0.28
    color: Qt.rgba(ink.r, ink.g, ink.b, hit.containsMouse && allowed ? 0.16 : 0.08)
    opacity: allowed ? 1 : 0.4
    Behavior on color { ColorAnimation { duration: 120 } }

    readonly property real r: width * 0.2
    readonly property bool isPower: kind === "power"
    // The arc leaves a gap at the top for power and at the upper right for restart.
    readonly property real a0: isPower ? -50 : 20
    readonly property real sweep: isPower ? 280 : 300
    readonly property real endA: (a0 + sweep) * Math.PI / 180
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: btn.accent; strokeWidth: btn.width * 0.055; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathAngleArc { centerX: btn.width / 2; centerY: btn.height / 2; radiusX: btn.r; radiusY: btn.r; startAngle: btn.a0; sweepAngle: btn.sweep }
        }
        ShapePath {         // the bar of the power symbol, or the arrow head of the restart symbol
            strokeColor: btn.accent; strokeWidth: btn.width * 0.055; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: btn.isPower
                    ? [Qt.point(btn.width / 2, btn.height / 2 - btn.r * 1.15), Qt.point(btn.width / 2, btn.height / 2 - btn.r * 0.1)]
                    : [Qt.point(btn.width / 2 + btn.r * Math.cos(btn.endA) + btn.r * 0.5, btn.height / 2 + btn.r * Math.sin(btn.endA) - btn.r * 0.05),
                       Qt.point(btn.width / 2 + btn.r * Math.cos(btn.endA), btn.height / 2 + btn.r * Math.sin(btn.endA)),
                       Qt.point(btn.width / 2 + btn.r * Math.cos(btn.endA) + btn.r * 0.1, btn.height / 2 + btn.r * Math.sin(btn.endA) + btn.r * 0.5)]
            }
        }
    }
    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: btn.allowed ? Qt.PointingHandCursor : Qt.ArrowCursor; onClicked: if (btn.allowed) btn.clicked() }
}
