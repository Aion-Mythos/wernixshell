// The Dash tab: one open sheet, no tiles. You and the weather beside the calendar, then system use and the music
// player as full-width rows, set apart by thin lines. The time is in the panel's clock strip (DashPanel.qml).
import QtQuick
import qs.components
import qs.modules.popouts
import qs.services

Item {
    id: tab
    implicitWidth: 780; implicitHeight: 480
    readonly property int edge: 12                 // the content keeps this far from the ends of the lines

    Profile { x: tab.edge; y: 8; width: 420; height: 96 }
    Row {
        x: tab.edge; y: 128; height: 130; spacing: 22
        Icon { id: sky; anchors.verticalCenter: parent.verticalCenter; text: Weather.ready ? Weather.sky.icon : "cloud_off"; size: 92; color: Theme.accent }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: 420 - sky.width - 22
            Label { text: Weather.ready ? Weather.fmt(Weather.temperature) : "--"; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 56 }
            Label { width: parent.width; elide: Text.ElideRight; text: Weather.ready ? Weather.sky.text : "No weather yet"; font.family: Theme.fontSerif; font.italic: true; font.pixelSize: 22 }
            Label { width: parent.width; elide: Text.ElideRight; text: Weather.place; color: Theme.textDim; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 13 }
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
