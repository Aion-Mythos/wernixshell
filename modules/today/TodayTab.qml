// The Today view. Left: the day from top to bottom, as high as the drawer. Right: the date, the week with its weather, the
// tasks, the month beside your note, and the focus session with the timers. Pick a day in the week or the month to see that
// one instead. On a low screen the right side scrolls.
import QtQuick
import Quickshell
import qs.components
import qs.modules.popouts
import qs.services
import "../../utils/Agenda.js" as Agenda
import "../../utils/Timers.js" as Format

Item {
    id: tab
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property int now: Agenda.numOf(clock.date)
    property int picked: 0                   // 0 follows today
    readonly property int day: picked || now
    readonly property bool today: day === now
    readonly property date shown: Agenda.dateOf(day)
    function pick(day) { picked = day === now ? 0 : day; }
    readonly property var events: Calendars.between(day, day + 1)
    readonly property var tasks: Planner.on(day)
    readonly property var next: Calendars.week.filter(e => e.time && e.start > clock.date.getTime() && e.start < clock.date.getTime() + 432e5).sort((a, b) => a.start - b.start)[0] ?? null
    readonly property var forecast: Weather.ready ? Weather.week[day - now] ?? null : null

    // The day stands on a block of its own that reaches the edge of the drawer.
    CutShape { x: -32; width: line.width + 32; height: parent.height + 32; topRight: 20; fill: Theme.surface; bottomLeft: Theme.barPosition === "right" ? 56 : 0 }
    DayLine { id: line; width: 324; height: parent.height + 32; day: tab.day; now: clock.date
              events: tab.events.filter(e => e.time); tasks: tab.tasks.filter(t => t.time) }

    Flickable {
        id: side
        anchors { left: line.right; leftMargin: 28; right: parent.right; top: parent.top; bottom: parent.bottom }
        contentHeight: Math.max(height, list.y + 230 + 16 + below.height)      // the list keeps at least this much
        clip: contentHeight > height
        boundsBehavior: Flickable.StopAtBounds
        // What the keyboard is on stays in view.
        readonly property Item focused: Window.activeFocusItem
        onFocusedChanged: Qt.callLater(reveal)            // later: while the view is being built nothing has its size yet
        onHeightChanged: { contentY = 0; Qt.callLater(reveal); }
        function reveal() {
            let inside = focused;
            while (inside && inside !== contentItem) inside = inside.parent;
            if (!inside || contentHeight <= height) return;
            const y = focused.mapToItem(contentItem, 0, 0).y;
            contentY = Math.max(0, Math.min(Math.max(y + Math.min(focused.height, height) - height, Math.min(contentY, y)), contentHeight - height));
        }

        Label { id: number; y: 5; height: 84; text: Qt.formatDate(tab.shown, "d"); font.family: Theme.fontTitle; font.pixelSize: 112; color: Theme.text }
        Column {
            anchors { left: number.right; leftMargin: 18; right: parent.right; verticalCenter: number.verticalCenter }
            Label { text: Qt.formatDate(tab.shown, "dddd"); font.family: Theme.fontTitle; font.pixelSize: 28 }
            Label { height: 24; text: Qt.formatDate(tab.shown, "MMMM yyyy"); font.pixelSize: 15 }
            Label { height: 20; width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; color: Theme.textDim
                    text: [tab.today && tab.next && tab.next.title + " in " + Format.length(Math.ceil((tab.next.start - clock.date.getTime()) / 6e4) * 60),
                           line.hidden > 0 && line.hidden + " more in the list"].filter(x => x).join(", ") }
        }
        Pill { visible: !tab.today; anchors.right: parent.right; color: Theme.surfaceHigh; implicitHeight: 32
               Label { text: "Back to today" }
               onClicked: tab.picked = 0 }

        Row {
            id: sky
            y: 98; height: 24; spacing: 8
            Icon { visible: tab.forecast !== null; height: 24; text: tab.today ? Weather.sky.icon : tab.forecast?.icon ?? ""; size: 22 }
            Label { visible: text !== ""; height: 24; font.pixelSize: 15
                    text: !tab.forecast ? "" : tab.today ? Weather.fmt(Weather.temperature) + " " + Weather.sky.text : Weather.fmt(tab.forecast.hi) + " / " + Weather.fmt(tab.forecast.lo) }
            Label { height: 24; color: Theme.textDim; width: Math.min(implicitWidth, side.width - x); elide: Text.ElideRight
                    text: !Weather.ready ? Weather.error || "Finding the weather…" : !tab.forecast ? "No forecast for this day" : !tab.today ? ""
                        : "Feels like " + Weather.fmt(Weather.feelsLike) + ", rain " + Weather.rainChance + "%, wind " + Math.round(Weather.wind) + " km/h" }
        }
        WeekWeather { id: week; y: 132; width: parent.width; day: tab.day; today: tab.now; onPicked: day => tab.pick(day) }

        DayList { id: list; y: week.y + week.height + 20; width: parent.width; height: below.y - 16 - y
                  day: tab.day; today: tab.today; events: tab.events; tasks: tab.tasks }

        Item {
            id: below
            width: parent.width; height: focus.y + focus.height
            y: side.contentHeight - height
            MonthGrid { id: month; width: 244; day: tab.day; today: tab.now; onPicked: day => tab.pick(day) }
            NoteBox { anchors { left: month.right; leftMargin: 24; right: parent.right } height: month.height }
            ListView {      // the timers that run or rang
                id: timers
                y: month.height + 16; width: parent.width; height: count === 0 ? 0 : Math.min(2, count) * 46 + 8
                spacing: 6; clip: true; bottomMargin: 14
                boundsBehavior: Flickable.StopAtBounds
                model: ScriptModel { values: Timers.list.filter(t => t.kind === "timer" || t.done); objectProp: "id" }
                delegate: TimerRow { width: timers.width }
            }
            FocusRow { id: focus; y: timers.y + timers.height; width: parent.width - 24 }
        }
    }
}
