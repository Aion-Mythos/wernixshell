// The time, then the date, smaller and dimmer. In a vertical bar: hours over minutes. Click for the calendar.
// SystemClock ticks once a minute, so it costs nothing.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Item {
    id: clockItem
    readonly property Item face: Theme.barVertical ? column : row
    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Row {
        id: row
        visible: !Theme.barVertical
        spacing: 10
        Label { id: time; text: Qt.formatTime(clock.date, Settings.timeFormat); font.family: Theme.fontClock; font.weight: Font.DemiBold; font.pixelSize: 15 }
        Label { anchors.baseline: time.baseline; text: Qt.formatDate(clock.date, "ddd d MMM"); font.family: Theme.fontScript; font.italic: true; font.pixelSize: 12; color: Theme.textDim }
    }
    Column {
        id: column
        visible: Theme.barVertical
        spacing: -2
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "HH"); font.family: Theme.fontClock; font.weight: Font.DemiBold; font.pixelSize: 15 }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "mm"); font.family: Theme.fontClock; font.pixelSize: 15; color: Theme.textDim }
    }
    MouseArea { anchors { fill: parent; margins: -6 } onClicked: PopoutState.toggle("clock", clockItem) }
}
