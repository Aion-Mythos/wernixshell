// The weather of today and the next six days, a line each.
import QtQuick
import qs.components
import qs.services
import "../../utils/Agenda.js" as Agenda

Column {
    id: week
    readonly property real line: Math.min(88, height / 7)
    Label { visible: !Weather.ready; text: Weather.error || "Finding the weather…"; font.pixelSize: 18; color: Theme.textDim }
    Repeater {
        model: Weather.ready ? Weather.week : []
        Item {
            id: row
            required property var modelData
            required property int index
            readonly property color ink: index === 0 ? Theme.accent : Theme.text
            width: week.width; height: week.line
            Label { anchors.verticalCenter: parent.verticalCenter; text: row.index === 0 ? "Today" : Qt.formatDate(Agenda.dateOf(Planner.today + row.index), "dddd"); font.pixelSize: 28; color: row.ink }
            Icon { x: parent.width * 0.52; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.icon; size: 32; color: row.ink }
            Label { id: high; anchors { right: low.left; rightMargin: 24; verticalCenter: parent.verticalCenter } text: Weather.fmt(row.modelData.hi); font.pixelSize: 28; color: row.ink }
            Label { id: low; anchors { right: parent.right; baseline: high.baseline } width: 44; horizontalAlignment: Text.AlignRight; text: Weather.fmt(row.modelData.lo); font.pixelSize: 22; color: Theme.textDim }
        }
    }
}
