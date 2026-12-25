// Timers: the focus session as a hexagon, a few lengths to start a timer with one click, and the timers that are running.
// Quick starts one of any length with a name: "timer 10m tea".
import QtQuick
import Quickshell
import qs.components
import qs.services

Column {
    id: col
    spacing: 16
    width: 300
    property int most: 5                     // timers shown before the list scrolls

    FocusDial { anchors.horizontalCenter: parent.horizontalCenter }
    Label {
        visible: Timers.sessionsToday > 0
        anchors.horizontalCenter: parent.horizontalCenter
        text: Timers.sessionsToday + (Timers.sessionsToday === 1 ? " focus session today" : " focus sessions today"); color: Theme.textDim; font.pixelSize: 12
    }
    Row {
        spacing: 4
        Repeater {
            model: [1, 5, 10, 15, 30]
            HexButton {
                id: chip
                required property int modelData
                size: 65; tip: "Start a timer of " + modelData + " min"
                onClicked: Timers.add("timer", chip.modelData * 60)
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: chip.modelData; font.pixelSize: 18; font.family: Theme.fontTitle }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: "min"; font.pixelSize: 11; color: Theme.textDim }
            }
        }
    }
    ListView {
        id: view
        width: parent.width; height: Math.min(contentHeight, col.most * 46 - 6)
        visible: count > 0
        spacing: 6
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: ScriptModel { values: Timers.list.filter(t => t.kind === "timer" || t.done); objectProp: "id" }
        delegate: TimerRow { width: view.width }
    }
}
