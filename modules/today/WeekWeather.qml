// Today and the next six days with their weather. Press a day to see it on the line and in the list.
import QtQuick
import qs.components
import qs.services
import "../../utils/Agenda.js" as Agenda

Row {
    id: root
    property int day                         // the picked day
    property int today
    signal picked(int day)
    height: 88
    Repeater {
        model: 7
        Rectangle {
            id: box
            required property int index
            readonly property var sky: Weather.ready ? Weather.week[index] ?? null : null
            readonly property bool on: root.day === root.today + index
            readonly property color dim: on ? Theme.textOnAccent : Theme.textDim
            width: root.width / 7; height: root.height
            color: on ? Theme.accent : over.hovered ? Theme.surfaceTop : Theme.surfaceHigh
            Column {
                anchors.centerIn: parent
                Label { anchors.horizontalCenter: parent.horizontalCenter; height: 18; text: Qt.formatDate(Agenda.dateOf(root.today + box.index), "ddd"); font.pixelSize: 12; color: box.dim }
                Icon { visible: box.sky !== null; anchors.horizontalCenter: parent.horizontalCenter; height: 24; text: box.sky?.icon ?? ""; size: 20; color: box.dim }
                Label { visible: box.sky !== null; anchors.horizontalCenter: parent.horizontalCenter; height: 18; text: box.sky ? Weather.fmt(box.sky.hi) : ""; font.weight: Font.DemiBold; color: box.on ? Theme.textOnAccent : Theme.text }
                Label { visible: box.sky !== null; anchors.horizontalCenter: parent.horizontalCenter; height: 16; text: box.sky ? Weather.fmt(box.sky.lo) : ""; font.pixelSize: 12; color: box.dim }
            }
            HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: root.picked(root.today + box.index) }
        }
    }
}
