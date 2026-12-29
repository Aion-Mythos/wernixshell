// A square tile with a drawn power or restart symbol (no icon font needed). Dimmed when the action is not allowed.
// It has to be held (pointer, Enter or Space) for 700 ms and fills meanwhile, like the shell's HoldFill.qml.
import QtQuick
import QtQuick.Shapes

Rectangle {
    id: btn
    property string kind: "power"           // "power" | "reboot"
    property bool allowed: true
    property color ink: "#E6EAED"
    property color accent: "#9EB9CB"
    signal clicked()
    property bool keyDown: false
    readonly property bool down: allowed && (keyDown || (hit.pressed && hit.containsMouse))
    property real progress: 0
    onDownChanged: if (down) run.restart(); else { run.stop(); progress = 0; }
    NumberAnimation { id: run; target: btn; property: "progress"; from: 0; to: 1; duration: 700; onFinished: btn.clicked() }
    function key(e, pressed) {
        if (e.key !== Qt.Key_Return && e.key !== Qt.Key_Enter && e.key !== Qt.Key_Space) return;
        if (!e.isAutoRepeat) keyDown = pressed;
        e.accepted = true;
    }
    activeFocusOnTab: allowed
    onActiveFocusChanged: if (!activeFocus) keyDown = false
    Keys.onPressed: e => btn.key(e, true)
    Keys.onReleased: e => btn.key(e, false)
    border { width: activeFocus ? 2 : 0; color: accent }
    Accessible.role: Accessible.Button
    Accessible.name: isPower ? "Shut down" : "Restart"
    Accessible.onPressAction: if (allowed) btn.clicked()
    Item {      // the fill rises from the bottom
        anchors.bottom: parent.bottom; width: parent.width; height: parent.height * btn.progress; clip: true
        Rectangle { anchors.bottom: parent.bottom; width: btn.width; height: btn.height; radius: btn.radius; color: Qt.rgba(btn.accent.r, btn.accent.g, btn.accent.b, 0.35) }
    }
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
    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; cursorShape: btn.allowed ? Qt.PointingHandCursor : Qt.ArrowCursor }
}
