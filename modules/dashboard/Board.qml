// The dashboard's board, everything at once. Left, the widest part: the processor as one solid block, graphs of memory,
// network, disk and temperature, the busiest programs, the battery and today's time per app. Right: you, and the music.
import QtQuick

FocusScope {
    id: board
    readonly property bool tight: height < 850                  // a low screen
    readonly property int gap: tight ? 16 : 28
    Component.onCompleted: Qt.callLater(music.focusInput)       // so Space plays and pauses at once

    Item {
        id: computer
        width: Math.round((parent.width - 1.4 * board.gap) * 0.63); height: parent.height
        ProcessorBlock { id: processor; width: parent.width; height: Math.round(parent.height * 0.29) }
        GraphGrid { id: graphs; anchors { top: processor.bottom; topMargin: board.gap } width: parent.width; height: Math.round(parent.height * 0.36); gap: board.gap }
        BusyPrograms { anchors { top: graphs.bottom; topMargin: board.gap; bottom: parent.bottom } width: (parent.width - board.gap) / 2 }
        BatteryRow { id: battery; anchors { top: graphs.bottom; topMargin: board.gap; right: parent.right } width: (parent.width - board.gap) / 2 }
        AppTime { anchors { top: battery.bottom; topMargin: battery.height > 0 ? board.gap / 2 : 0; bottom: parent.bottom; right: parent.right } width: battery.width }
    }
    UserCard { id: user; anchors { left: computer.right; leftMargin: 1.4 * board.gap; right: parent.right } height: board.tight ? 170 : 228 }
    PlayerCard { id: music; anchors { left: user.left; right: parent.right; top: user.bottom; topMargin: board.gap; bottom: parent.bottom } }
}
