// One countdown in the list of timers: its name, the time left, pause and remove. A solid block once it rang.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: row
    required property var modelData
    readonly property bool paused: !modelData.done && modelData.endsAt === 0
    height: 40
    radius: Theme.radius(8)
    color: modelData.done ? Theme.accent : Theme.surfaceHigh

    Icon { id: mark; x: 12; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.done ? "alarm" : "timer"; size: 18
           color: row.modelData.done ? Theme.textOnAccent : Theme.textDim }
    Label { anchors { left: mark.right; leftMargin: 10; right: time.left; rightMargin: 8; verticalCenter: parent.verticalCenter } elide: Text.ElideRight
            text: Timers.name(row.modelData); color: row.modelData.done ? Theme.textOnAccent : Theme.text }
    Label { id: time; anchors { right: buttons.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
            text: row.modelData.done ? "Time is up" : Timers.time(row.modelData)
            color: row.modelData.done ? Theme.textOnAccent : row.paused ? Theme.textDim : Theme.text }
    Row {
        id: buttons
        anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
        Pill { flat: true; padding: 5; visible: !row.modelData.done
               Icon { text: row.paused ? "play_arrow" : "pause"; size: 18 }
               onClicked: Timers.toggle(row.modelData) }
        Pill { flat: true; padding: 5
               Icon { text: "close"; size: 18; color: row.modelData.done ? Theme.textOnAccent : Theme.text }
               onClicked: Timers.remove(row.modelData) }
    }
}
