// What is next today, in large rows: late tasks, today's tasks and events, as many as fit. Press a task to tick it off.
import QtQuick
import Quickshell
import qs.components
import qs.services
import "../../utils/Agenda.js" as Agenda
import "../../utils/DayLine.js" as Line

Item {
    id: list
    property date date
    readonly property int day: Agenda.numOf(date)
    readonly property var rows: {
        const all = Line.rows({ today: true, end: Agenda.dateOf(day + 1).getTime(), tasks: Planner.sorted, dayTasks: Planner.on(day), events: Calendars.between(day, day + 1),
                                upcoming: [], due: t => Agenda.due(t), showDone: false });
        const later = all.findIndex(r => r.kind === "later");
        return (later < 0 ? all : all.slice(0, later)).filter(r => r.kind === "task" || (r.kind === "event" && r.item.end > date.getTime()));
    }
    readonly property int fit: Math.max(1, Math.min(4, Math.floor((height - 32) / 56)))

    Label { visible: list.rows.length === 0; text: "Nothing left for today"; font.pixelSize: 28; color: Theme.textDim }
    Column {
        width: parent.width
        Repeater {
            model: ScriptModel { values: list.rows.slice(0, list.fit); objectProp: "id" }
            Item {
                id: row
                required property var modelData
                readonly property var it: modelData.item
                readonly property bool task: modelData.kind === "task"
                readonly property bool late: task && Planner.late(it)
                width: at.x + at.width; height: 56              // only the words react to the pointer
                Hex { id: tick; visible: row.task; anchors.verticalCenter: parent.verticalCenter; size: 28; lineWidth: 2; line: row.late ? Theme.error : Theme.accent
                      fill: over.hovered ? Qt.alpha(line, 0.35) : "transparent" }
                Icon { visible: !row.task; anchors.verticalCenter: parent.verticalCenter; text: "event"; size: 28; color: Theme.accent }
                Label { id: name; anchors { left: tick.right; leftMargin: 20; verticalCenter: parent.verticalCenter }
                        width: Math.min(implicitWidth, list.width - x - at.implicitWidth - 20); elide: Text.ElideRight
                        text: row.task ? row.it.text : row.it.title; textFormat: Text.PlainText; font.pixelSize: 28 }
                Label { id: at; anchors { left: name.right; leftMargin: 20; baseline: name.baseline }
                        text: row.task ? Planner.when(row.it, list.day) : Calendars.when(row.it, list.day); font.pixelSize: 18; color: row.late ? Theme.error : Theme.textDim }
                HoverHandler { id: over; enabled: row.task; cursorShape: Qt.PointingHandCursor }
                TapHandler { enabled: row.task && !row.it.ahead; onTapped: Planner.toggle(row.it) }
            }
        }
        Label { visible: list.rows.length > list.fit; height: 32; verticalAlignment: Text.AlignBottom; text: "and " + (list.rows.length - list.fit) + " more"; font.pixelSize: 18; color: Theme.textDim
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: TodayState.show(0) } }
    }
}
