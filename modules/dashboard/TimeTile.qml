// The time stacked top to bottom in the accent colour, with the weekday at the bottom.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Tile {
    id: tile
    tone: Theme.accent; ink: Theme.textOnAccent; glass: 0.95
    SystemClock { id: clock; precision: SystemClock.Minutes }
    readonly property bool twelve: Settings.region.clock === "12"
    Column {
        anchors.centerIn: parent
        spacing: 2
        Label { anchors.horizontalCenter: parent.horizontalCenter; color: tile.ink; font.family: Theme.fontClock; font.weight: Font.Medium; font.pixelSize: 46
                text: tile.twelve ? Qt.formatTime(clock.date, "h AP").split(" ")[0] : Qt.formatTime(clock.date, "HH") }
        Column { anchors.horizontalCenter: parent.horizontalCenter; spacing: 4
            Repeater { model: 3; Rectangle { width: 6; height: 6; radius: 3; color: tile.ink; opacity: 0.6 } } }
        Label { anchors.horizontalCenter: parent.horizontalCenter; color: tile.ink; font.family: Theme.fontClock; font.weight: Font.Medium; font.pixelSize: 46
                text: Qt.formatTime(clock.date, "mm") }
        Label { visible: tile.twelve; anchors.horizontalCenter: parent.horizontalCenter; color: tile.ink; font.family: Theme.fontHeading; font.weight: Font.DemiBold; font.pixelSize: 15
                text: Qt.formatTime(clock.date, "AP") }
    }
    Label { anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom } color: tile.ink; font.family: Theme.fontScript; font.italic: true; font.pixelSize: 14
            text: Qt.formatDate(clock.date, "ddd") }
}
