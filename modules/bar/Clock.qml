// The time and the date. In a vertical bar the hours stand over the minutes, large, with the day under them.
// SystemClock ticks once a minute, so it costs nothing. Click for the Today view.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.services

Item {
    id: clockItem
    property var action: () => TodayState.toggle()      // what a click does
    readonly property Item face: Theme.barVertical ? column : row
    implicitWidth: face.implicitWidth
    implicitHeight: face.implicitHeight
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Row {
        id: row
        visible: !Theme.barVertical
        spacing: 10
        Label { id: time; text: Qt.formatTime(clock.date, Settings.timeFormat); font.family: Theme.fontTitle; font.pixelSize: 18; color: Theme.barText }
        Label { anchors.baseline: time.baseline; text: Qt.formatDate(clock.date, "ddd d MMM"); font.pixelSize: 12; color: Theme.barDim }
    }
    Column {
        id: column
        visible: Theme.barVertical
        spacing: -3
        // "hh" is the 12-hour form only next to "AP", so the hours are cut from that.
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Settings.region.clock === "12" ? Qt.formatTime(clock.date, "hh AP").slice(0, 2) : Qt.formatTime(clock.date, "HH")
                font.family: Theme.fontTitle; font.pixelSize: 22; color: Theme.barText }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "mm"); font.family: Theme.fontTitle; font.pixelSize: 22; color: Theme.barText }
        Item { width: 1; height: 8 }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "ddd"); font.pixelSize: 11; color: Theme.barText }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(clock.date, "d"); font.pixelSize: 11; color: Theme.barText }
    }
    MouseArea { anchors { fill: parent; margins: -6 } onClicked: clockItem.action() }
}
