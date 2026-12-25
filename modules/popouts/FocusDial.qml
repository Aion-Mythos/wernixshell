// The focus session as a hexagon whose edge empties while it runs, with the time in the middle. Before one starts it shows
// how long the next one is (Settings > Timers & work).
import QtQuick
import QtQuick.Shapes
import qs.components
import qs.config
import qs.services

Item {
    id: dial
    readonly property var session: Timers.session
    readonly property bool paused: session !== null && session.endsAt === 0
    readonly property color colour: session?.kind === "break" ? Theme.accent3 : Theme.accent
    readonly property real part: session ? Timers.remaining(session) / session.total : 1
    implicitWidth: 240; implicitHeight: 264

    // The edge from the top corner clockwise, as far as `part` goes (0..1; a little more closes the corner).
    function edge(part) {
        const at = i => { const a = (-90 + 60 * i) * Math.PI / 180, r = height / 2 - 8; return Qt.point(width / 2 + r * Math.cos(a), height / 2 + r * Math.sin(a)); };
        const whole = Math.floor(part * 6), rest = part * 6 - whole, out = [];
        for (let i = 0; i <= whole; i++) out.push(at(i));
        const a = at(whole), b = at(whole + 1);
        out.push(Qt.point(a.x + (b.x - a.x) * rest, a.y + (b.y - a.y) * rest));
        return out;
    }
    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: Theme.surfaceHigh; strokeWidth: 12; fillColor: "transparent"; joinStyle: ShapePath.MiterJoin; capStyle: ShapePath.FlatCap
                    PathPolyline { path: dial.edge(1.05) } }
        ShapePath { strokeColor: dial.session ? dial.colour : "transparent"; strokeWidth: 12; fillColor: "transparent"; joinStyle: ShapePath.MiterJoin; capStyle: ShapePath.FlatCap
                    PathPolyline { path: dial.edge(dial.part) } }
    }
    Column {
        anchors.centerIn: parent
        spacing: 6
        Label { anchors.horizontalCenter: parent.horizontalCenter; font.pixelSize: 15; color: Theme.textDim
                text: !dial.session ? "Focus" : (dial.session.kind === "break" ? "Break" : "Focus") + (dial.paused ? ", paused" : "") }
        Label { anchors.horizontalCenter: parent.horizontalCenter; font.family: Theme.fontTitle; font.pixelSize: 44
                text: dial.session ? Timers.time(dial.session) : Settings.timers.focus + ":00" }
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 6
            HexButton {
                id: play
                size: 60; base: Theme.accent; ink: Theme.textOnAccent
                tip: !dial.session ? "Start a focus session" : dial.paused ? "Go on" : "Pause"
                onClicked: { if (dial.session) Timers.toggle(dial.session); else Timers.startFocus(); }
                Icon { anchors.horizontalCenter: parent.horizontalCenter; text: dial.session && !dial.paused ? "pause" : "play_arrow"; size: 30; color: play.ink }
            }
            HexButton {
                visible: dial.session !== null
                size: 60; tip: "Stop"
                onClicked: Timers.remove(dial.session)
                Icon { anchors.horizontalCenter: parent.horizontalCenter; text: "stop"; size: 26 }
            }
        }
    }
}
