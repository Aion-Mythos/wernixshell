// A power or restart tile for the lock screen, drawn with shapes. It has to be held (pointer, Enter or Space), so a stray
// click cannot switch the machine off.
import QtQuick
import QtQuick.Shapes
import Quickshell
import qs.components
import qs.services

CutShape {
    id: btn
    property string kind: "power"           // "power" | "reboot"
    property bool preview: false             // in the Settings preview the buttons do nothing
    topRight: width * 0.2; bottomLeft: topRight
    fill: Qt.alpha(Theme.text, hit.containsMouse ? 0.16 : 0.08); lineWidth: 2; line: hold.down || activeFocus ? Theme.error : "transparent"
    Behavior on fill { ColorAnimation { duration: 120 } }
    function run() { if (!preview) Quickshell.execDetached(["systemctl", isPower ? "poweroff" : "reboot"]); }
    activeFocusOnTab: !preview
    onActiveFocusChanged: if (!activeFocus) hold.keyDown = false
    Keys.onPressed: e => { if (!preview && hold.key(e, true)) e.accepted = true; }
    Keys.onReleased: e => { if (hold.key(e, false)) e.accepted = true; }
    Accessible.role: Accessible.Button
    Accessible.name: isPower ? "Shut down" : "Restart"
    Accessible.onPressAction: btn.run()
    HoldFill {
        id: hold
        fill: Theme.error
        held: hit.pressed && hit.containsMouse
        topRight: btn.topRight; bottomLeft: btn.bottomLeft
        onDone: btn.run()
    }

    readonly property real r: width * 0.2
    readonly property bool isPower: kind === "power"
    readonly property real a0: isPower ? -50 : 20
    readonly property real sweep: isPower ? 280 : 300
    readonly property real endA: (a0 + sweep) * Math.PI / 180
    readonly property color ink: hold.progress > 0.5 ? Theme.c("onError") : Theme.accent
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            strokeColor: btn.ink; strokeWidth: btn.width * 0.055; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathAngleArc { centerX: btn.width / 2; centerY: btn.height / 2; radiusX: btn.r; radiusY: btn.r; startAngle: btn.a0; sweepAngle: btn.sweep }
        }
        ShapePath {         // the bar of the power symbol, or the arrow head of the restart symbol
            strokeColor: btn.ink; strokeWidth: btn.width * 0.055; fillColor: "transparent"; capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
            PathPolyline {
                path: btn.isPower
                    ? [Qt.point(btn.width / 2, btn.height / 2 - btn.r * 1.15), Qt.point(btn.width / 2, btn.height / 2 - btn.r * 0.1)]
                    : [Qt.point(btn.width / 2 + btn.r * Math.cos(btn.endA) + btn.r * 0.5, btn.height / 2 + btn.r * Math.sin(btn.endA) - btn.r * 0.05),
                       Qt.point(btn.width / 2 + btn.r * Math.cos(btn.endA), btn.height / 2 + btn.r * Math.sin(btn.endA)),
                       Qt.point(btn.width / 2 + btn.r * Math.cos(btn.endA) + btn.r * 0.1, btn.height / 2 + btn.r * Math.sin(btn.endA) + btn.r * 0.5)]
            }
        }
    }
    Label { visible: hit.containsMouse || btn.activeFocus || hold.down
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: btn.height * 0.08 }
            text: "Hold"; color: btn.ink; font.pixelSize: Math.max(10, btn.height * 0.08) }
    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; enabled: !btn.preview; cursorShape: Qt.PointingHandCursor }
}
