// The time stacked (hours over minutes) for the vertical bar. Click for the calendar, like the horizontal clock.
import QtQuick
import Quickshell
import qs.components
import qs.services

Item {
    id: item
    implicitWidth: 32; implicitHeight: col.implicitHeight
    SystemClock { id: clock; precision: SystemClock.Minutes }
    Column {
        id: col
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: -2
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "HH"); font.family: Theme.fontClock; font.weight: Font.Medium; font.pixelSize: 15 }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatTime(clock.date, "mm"); font.family: Theme.fontClock; font.pixelSize: 15; color: Theme.textDim }
    }
    MouseArea { anchors { fill: parent; margins: -4 } onClicked: PopoutState.toggle("clock", item) }
}
