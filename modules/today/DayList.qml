// The tasks and events of the picked day, with a field to add one. Today also has what is late on top and what comes later
// below; the ones you ticked off stay folded away at the end. Down goes from the field into the list, Enter ticks a task off,
// Delete removes it.
import QtQuick
import Quickshell
import qs.components
import qs.services
import "../../utils/Agenda.js" as Agenda
import "../../utils/DayLine.js" as Line

Item {
    id: list
    property int day
    property bool today
    property var events: []                  // the events of that day
    property var tasks: []                   // the tasks of that day
    property bool showDone: false
    readonly property var rows: Line.rows({ today, end: Agenda.dateOf(day + 1).getTime(), tasks: Planner.sorted, dayTasks: tasks, events, upcoming: Calendars.upcoming,
                                            due: t => Agenda.due(t), showDone })
    Component.onCompleted: field.focusInput()
    function press() { view.currentItem?.press(); }

    Label { id: title; height: 28; text: "Tasks"; font.pixelSize: 22; font.weight: Font.DemiBold }
    Label {      // while you type: the day it understood
        anchors { left: title.right; leftMargin: 12; baseline: title.baseline }
        color: field.text !== "" ? Theme.text : Theme.textDim
        text: field.text !== "" ? Planner.whenTyped(field.text, list.day) || "No day" : Planner.tasks.length === 0 ? "" : Planner.open === 0 ? "All done" : Planner.open + " to do"
    }
    TextBox {
        id: field
        y: 38; width: parent.width; implicitHeight: 44
        placeholder: list.today ? "Add a task: call Ali tomorrow 5pm" : "Add a task for this day"
        tabStop: false                       // Tab goes into the list below
        onEntered: text => { if (Planner.add(text, list.day)) field.text = ""; }
        Keys.onDownPressed: view.enter()
        Keys.onTabPressed: event => { event.accepted = view.count > 0; view.enter(); }
    }
    ListView {
        id: view
        y: 90; width: parent.width; height: parent.height - y
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        activeFocusOnTab: true
        currentIndex: -1
        function enter() { if (count === 0) return; currentIndex = Math.max(0, currentIndex); forceActiveFocus(); }
        Keys.onUpPressed: { if (currentIndex > 0) currentIndex--; else field.focusInput(); }
        Keys.onReturnPressed: list.press()
        Keys.onSpacePressed: list.press()
        Keys.onDeletePressed: { const r = list.rows[currentIndex]; if (r?.kind === "task" && !r.item.ahead) Planner.remove(r.item); }
        model: ScriptModel { values: list.rows; objectProp: "id" }
        delegate: Loader {
            id: slot
            required property var modelData
            required property int index
            readonly property bool current: view.activeFocus && view.currentIndex === index
            width: view.width
            sourceComponent: ({ event, task, later, done })[modelData.kind]
            function press() { item?.press?.(); }
            Component { id: event; EventRow { modelData: slot.modelData.item; current: slot.current; day: list.day } }
            Component { id: task; TaskRow { modelData: slot.modelData.item; current: slot.current; day: list.day } }
            Component { id: later; Item { implicitHeight: 36
                Label { x: 8; y: 14; text: "Later"; color: Theme.textDim; font.pixelSize: 12 } } }
            Component { id: done; Item {
                implicitHeight: 44
                function press() { list.showDone = !list.showDone; }
                Pill { y: 12; flat: true; padding: 8; color: slot.current ? Theme.accent : "transparent"
                       Label { anchors.verticalCenter: parent.verticalCenter; text: slot.modelData.count + " done"; color: slot.current ? Theme.textOnAccent : Theme.textDim }
                       Icon { text: list.showDone ? "expand_less" : "expand_more"; size: 16; color: slot.current ? Theme.textOnAccent : Theme.textDim }
                       onClicked: parent.press() }
                Pill { y: 12; visible: list.showDone && list.today; anchors.right: parent.right; color: Theme.surfaceHigh
                       Label { text: "Remove all done" }
                       onClicked: Planner.clearDone() }
            } }
        }
        Label { visible: view.count === 0; x: 8; y: 8; width: parent.width - 16; wrapMode: Text.Wrap; color: Theme.textDim
                text: list.today ? "Nothing to do. Type a task above; add a day or a time and it reminds you." : "Nothing on this day. What you type above is added to it." }
    }
}
