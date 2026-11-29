// CPU, memory and disk as three rings in one tall tile.
import QtQuick
import qs.components
import qs.services

Tile {
    id: tile
    tone: Theme.c("secondaryContainer"); ink: Theme.c("onSecondaryContainer")
    Column {
        anchors.centerIn: parent
        spacing: 12
        Repeater {
            model: [{ icon: "memory", t: "CPU", v: SystemStats.cpu, c: Theme.accent }, { icon: "developer_board", t: "Memory", v: SystemStats.memory, c: Theme.accent3 },
                    { icon: "hard_drive", t: "Disk", v: SystemStats.disk, c: Theme.text }]
            Column { required property var modelData; spacing: 2; anchors.horizontalCenter: parent.horizontalCenter
                Ring { anchors.horizontalCenter: parent.horizontalCenter; width: 78; height: 78; thickness: 8; icon: modelData.icon; colour: modelData.c
                       track: Qt.alpha(tile.ink, 0.16); value: modelData.v; text: Math.round(modelData.v * 100) + "%" }
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; color: tile.ink; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 11 } }
        }
    }
}
