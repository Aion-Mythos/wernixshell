// "Sun 29 Nov  12:50 AM": the date in an italic face, the time in the clock font. Click for the calendar.
// SystemClock ticks once a minute, so it costs nothing.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Item {
    id: clockItem
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Row {
        id: row
        spacing: 10
        Label { text: Qt.formatDate(clock.date, "ddd d MMM"); font.family: Theme.fontScript; font.italic: true; font.pixelSize: 14; color: Theme.textDim }
        Label { text: Qt.formatTime(clock.date, Settings.timeFormat); font.family: Theme.fontClock; font.weight: Font.Medium; font.pixelSize: 14 }
    }
    MouseArea { anchors { fill: parent; margins: -6 } onClicked: PopoutState.toggle("clock", clockItem) }
}
