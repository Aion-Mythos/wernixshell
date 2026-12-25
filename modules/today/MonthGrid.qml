// The month: press a day to see it on the line and in the list. The picked day is a filled hexagon, a tiny one marks a day
// with something on it (what comes every day is left out). With the keyboard on it, the arrows move by days and weeks.
import QtQuick
import qs.components
import qs.services
import "../../utils/Agenda.js" as Agenda

Item {
    id: grid
    property int day                         // the picked day
    property int today
    signal picked(int day)
    property int first: monthOf(day)         // the first day of the month you look at
    onDayChanged: first = monthOf(day)
    function monthOf(n) { return n - Agenda.parts(n).d + 1; }
    function move(by) { const p = Agenda.parts(first); first = Agenda.numOf(new Date(p.y, p.m + by, 1)); }
    readonly property int start: first - Agenda.iso(first)
    readonly property var busy: {
        const out = {};
        for (const e of Calendars.between(start, start + 42))
            for (let n = Math.max(start, Agenda.numOf(new Date(e.start))); n <= Agenda.numOf(new Date(Math.max(e.start, e.end - 1))); n++) out[n] = true;
        for (let n = start; n < start + 42; n++) if (Planner.on(n).some(t => !t.done && t.repeat !== "daily" && t.repeat !== "weekdays")) out[n] = true;
        return out;
    }
    readonly property real cell: width / 7
    implicitHeight: 56 + 6 * 30

    activeFocusOnTab: true
    readonly property var steps: ({ [Qt.Key_Left]: -1, [Qt.Key_Right]: 1, [Qt.Key_Up]: -7, [Qt.Key_Down]: 7 })
    Keys.onShortcutOverride: event => { if (steps[event.key]) event.accepted = true; }        // else Left and Right change the view
    Keys.onPressed: event => { if (steps[event.key]) { picked(day + steps[event.key]); event.accepted = true; } }

    Label { height: 24; text: Qt.formatDate(Agenda.dateOf(grid.first), "MMMM yyyy"); font.pixelSize: 15; font.weight: Font.DemiBold }
    Row {
        anchors.right: parent.right
        Repeater {
            model: [[-1, "chevron_left"], [1, "chevron_right"]]
            Pill { required property var modelData; flat: true; padding: 4; implicitHeight: 24
                   Icon { text: modelData[1]; size: 18; color: Theme.textDim }
                   onClicked: grid.move(modelData[0]) }
        }
    }
    Row {
        y: 30
        Repeater { model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
            Label { required property string modelData; width: grid.cell; height: 20; text: modelData; color: Theme.textDim; font.pixelSize: 11; horizontalAlignment: Text.AlignHCenter } }
    }
    Grid {
        y: 56; columns: 7
        Repeater {
            model: 42
            Item {
                id: box
                required property int index
                readonly property int number: grid.start + index
                readonly property bool on: number === grid.day
                readonly property bool isToday: number === grid.today
                width: grid.cell; height: 30
                Hex { anchors.centerIn: parent; visible: box.on || over.hovered; size: 34; fill: box.on ? Theme.accent : Theme.surfaceHigh
                      line: box.on && grid.activeFocus ? Theme.text : "transparent"; lineWidth: 2 }
                Label { anchors.centerIn: parent; text: Agenda.parts(box.number).d; font.weight: box.on || box.isToday ? Font.DemiBold : Font.Normal
                        opacity: Agenda.monthLength(Agenda.parts(grid.first).y, Agenda.parts(grid.first).m) > box.number - grid.first && box.number >= grid.first || box.on ? 1 : 0.4
                        color: box.on ? Theme.textOnAccent : box.isToday ? Theme.accent : Theme.text }
                Hex { visible: grid.busy[box.number] === true; anchors.horizontalCenter: parent.horizontalCenter; y: 23; size: 5
                      fill: box.on ? Theme.textOnAccent : Theme.textDim }
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: grid.picked(box.number) }
            }
        }
    }
}
