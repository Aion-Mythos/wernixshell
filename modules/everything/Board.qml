// The biggest dashboard's board. Left: your day or your projects, as in the Today drawer. Middle: the processor, the live
// graphs, the busiest programs and the music. Right: the control panel. A narrow screen leaves out the middle, a low one the programs.
import QtQuick
import qs.modules.dashboard
import qs.modules.notifications
import qs.modules.today
import qs.services

FocusScope {
    id: board
    readonly property bool wide: width > 1500
    readonly property bool tall: height > 900
    readonly property int gap: 36
    readonly property bool inside: controls.inside          // Escape is for something open in the control panel
    Keys.onEscapePressed: controls.leave()
    Component.onCompleted: Qt.callLater(() => day.forceActiveFocus())       // not the notifications, as in the panel

    FocusScope {
        id: day
        width: board.wide ? 796 : controls.x - board.gap; height: parent.height
        focus: true
        TabBar { id: names; width: parent.width }
        Loader {
            y: names.height + 20; width: parent.width; height: parent.height - y
            focus: true
            source: ["../today/TodayTab.qml", "../today/WorkTab.qml"][TodayState.view]
        }
    }

    Item {
        id: computer
        visible: board.wide
        anchors { left: day.right; leftMargin: board.gap; right: controls.left; rightMargin: board.gap; top: parent.top; bottom: parent.bottom }
        ProcessorBlock { id: processor; width: parent.width; height: 184 }
        GraphGrid { id: graphs; anchors { top: processor.bottom; topMargin: 20 } width: parent.width; height: 344; across: 1; gap: 12 }
        BusyPrograms { id: programs; visible: board.tall; anchors { top: graphs.bottom; topMargin: 20 } width: parent.width; height: visible ? 28 + 4 * 32 : 0 }
        PlayerCard { lyrics: false; anchors { top: programs.bottom; topMargin: 20; bottom: parent.bottom } width: parent.width }
    }

    ControlPanel { id: controls; width: 396; height: parent.height; anchors.right: parent.right; onDone: DashboardState.everything = false }
}
