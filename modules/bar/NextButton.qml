// What is next, beside the clock: "Design review in 20 min", in the accent colour for its last ten minutes and in the
// error colour when a task is late. It is not there when nothing is soon (see utils/Bar.js). Click for the Today view.
// A timer or focus session takes its place with the time left, filled with the accent colour when the time is up; click
// for all timers. A vertical bar only has room for the icon.
import QtQuick
import Quickshell
import qs.components
import qs.services
import "../../utils/Agenda.js" as Agenda
import "../../utils/Bar.js" as Logic

BarButton {
    id: button
    property int room: 200                    // the most the title may take
    readonly property var timer: Timers.next
    readonly property bool rang: timer?.done ?? false
    readonly property var next: timer ? null : Logic.next(Planner.sorted, Calendars.week, clock.date.getTime(), Agenda.due)
    readonly property color colour: rang ? Theme.barOnMark : next?.state === "late" ? Theme.barError : next?.state === "near" ? Theme.barMark : Theme.barText
    visible: timer !== null || next !== null
    padding: Theme.barVertical ? 5 : 10
    flat: !rang
    color: rang ? Theme.barMark : "transparent"
    onClicked: if (timer) PopoutState.toggle("timers", button); else TodayState.show(0)

    SystemClock { id: clock; precision: SystemClock.Minutes }
    Icon { visible: Theme.barVertical || button.timer !== null; anchors.verticalCenter: parent.verticalCenter; color: button.colour
           text: button.next ? (button.next.task ? "checklist" : "event")
               : button.rang ? "alarm" : button.timer?.kind === "focus" ? "target" : button.timer?.kind === "break" ? "coffee" : "timer" }
    Label { visible: !Theme.barVertical && text !== ""; anchors.verticalCenter: parent.verticalCenter; color: button.colour
            width: Math.min(implicitWidth, button.room); elide: Text.ElideRight; textFormat: Text.PlainText
            text: button.next?.title ?? (button.timer ? button.rang ? Timers.name(button.timer) : button.timer.label : "") }
    Label { visible: !Theme.barVertical && text !== ""; anchors.verticalCenter: parent.verticalCenter
            color: button.next?.state === "soon" ? Theme.barDim : button.colour
            text: button.next?.when ?? (button.timer && !button.rang ? Timers.time(button.timer) : "") }
}
