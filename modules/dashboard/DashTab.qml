// The Dash tab: one open sheet, no tiles. The time, you and the weather beside the calendar, then system use and the
// music player as full-width rows, set apart by thin lines.
import QtQuick
import qs.components
import qs.modules.popouts
import qs.services

Item {
    id: tab
    implicitWidth: 780; implicitHeight: 480
    readonly property int edge: 12                 // the content keeps this far from the ends of the lines

    SheetClock { x: tab.edge; y: 0 }
    Profile { x: tab.edge; y: 190; width: 226; height: 72 }
    Rectangle { x: 252; y: 198; width: 1; height: 56; color: Theme.outline }
    Row {
        x: 270; y: 190; height: 72; spacing: 12
        Icon { id: sky; anchors.verticalCenter: parent.verticalCenter; text: Weather.ready ? Weather.sky.icon : "cloud_off"; size: 40; color: Theme.accent }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: 456 - 270 - sky.width - 12
            Label { text: Weather.ready ? Weather.fmt(Weather.temperature) : "--"; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 26 }
            Label { width: parent.width; elide: Text.ElideRight; text: Weather.ready ? Weather.sky.text : "No weather yet"; font.family: Theme.fontSerif; font.pixelSize: 15 }
            Label { width: parent.width; elide: Text.ElideRight; text: Weather.place; color: Theme.textDim; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 12 }
        }
    }
    CalendarPopout { x: 780 - tab.edge - width; y: 4; width: 292 }

    Rectangle { y: 286; width: parent.width; height: 1; color: Theme.outline }
    Row {
        id: stats
        x: tab.edge; y: 308; width: parent.width - tab.edge * 2; spacing: 32
        readonly property real each: (width - spacing * 2) / 3
        StatBar { width: stats.each; icon: "memory"; name: "CPU"; value: SystemStats.cpu }
        StatBar { width: stats.each; icon: "developer_board"; name: "Memory"; value: SystemStats.memory; colour: Theme.accent2 }
        StatBar { width: stats.each; icon: "hard_drive"; name: "Disk"; value: SystemStats.disk; colour: Theme.accent3 }
    }
    Rectangle { y: 366; width: parent.width; height: 1; color: Theme.outline }
    PlayerRow { x: tab.edge; y: 384; width: parent.width - tab.edge * 2; height: 80 }
}
