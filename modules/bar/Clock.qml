// "Sun 29 Nov  12:50 AM": the date in an italic face, the time in the clock font. The dashboard shows the same clock,
// only bigger (`size`), so it can grow out of the one in the bar. SystemClock ticks once a minute, so it costs nothing.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Item {
    id: clockItem
    property real size: 14
    implicitWidth: row.implicitWidth
    implicitHeight: row.implicitHeight
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Row {
        id: row
        spacing: clockItem.size * 0.7
        Label { anchors.baseline: time.baseline; text: Qt.formatDate(clock.date, "ddd d MMM"); font.family: Theme.fontScript; font.italic: true; font.pixelSize: clockItem.size; color: Theme.textDim }
        Label { id: time; text: Qt.formatTime(clock.date, Settings.timeFormat); font.family: Theme.fontClock; font.weight: Font.Medium; font.pixelSize: clockItem.size }
    }
}
