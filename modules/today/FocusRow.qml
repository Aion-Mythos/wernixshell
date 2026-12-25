// The focus session in one row: a hexagon whose edge runs out, with the start and pause button in it, the time left, and stop.
import QtQuick
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services

Item {
    id: root
    readonly property var session: Timers.session
    readonly property bool paused: session !== null && session.endsAt === 0
    readonly property real part: session ? Timers.remaining(session) / session.total : 0
    implicitHeight: 56
    function press() { if (session) Timers.toggle(session); else Timers.startFocus(); }

    Hex {
        id: button
        size: 56
        fill: over.hovered || activeFocus ? Theme.surfaceTop : Theme.surfaceHigh
        activeFocusOnTab: true
        Keys.onReturnPressed: root.press()
        Keys.onSpacePressed: root.press()
        Shape {      // the edge that is left of the session, from the top around
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: root.session || button.activeFocus ? Theme.accent : "transparent"; strokeWidth: 4; fillColor: "transparent"; joinStyle: ShapePath.MiterJoin
                PathPolyline {
                    path: {
                        const sides = root.session ? 6 * root.part : 6, whole = Math.floor(sides), out = [];
                        for (let i = 0; i <= whole; i++) out.push(button.corner(i));
                        const a = button.corner(whole), b = button.corner(whole + 1), rest = sides - whole;
                        if (rest > 0) out.push(Qt.point(a.x + (b.x - a.x) * rest, a.y + (b.y - a.y) * rest));
                        return out;
                    }
                }
            }
        }
        Icon { anchors.centerIn: parent; text: root.session && !root.paused ? "pause" : "play_arrow"; size: 24 }
        HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: root.press() }
    }
    Column {
        anchors { left: button.right; leftMargin: 14; verticalCenter: parent.verticalCenter }
        Label { text: root.session ? Timers.time(root.session) : Settings.timers.focus + " min"; font.pixelSize: 22; color: root.paused ? Theme.textDim : Theme.text }
        Label { color: Theme.textDim; font.pixelSize: 12
                text: root.session ? (root.session.kind === "break" ? "Break" : "Focus") + (root.paused ? ", paused" : "")
                    : Timers.sessionsToday > 0 ? "Focus, " + Timers.sessionsToday + " done today" : "Start a focus session" }
    }
    Pill {
        visible: root.session !== null
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        color: Theme.surfaceHigh; implicitHeight: 32
        Label { text: "Stop" }
        onClicked: Timers.remove(root.session)
    }
}
