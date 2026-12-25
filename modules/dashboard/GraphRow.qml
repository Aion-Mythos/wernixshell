// One reading of the computer: its name and what it means, a large figure, and a live graph under it. With `names`, two words,
// it has two lines, and says which is which.
import QtQuick
import qs.components
import qs.services

Item {
    id: row
    property string name
    property string detail
    property string value
    property string unit
    property bool high: false
    property var names: []
    property string second                   // the figure of the second line
    property alias values: graph.values
    property alias others: graph.others
    property alias ceiling: graph.ceiling
    property alias write: graph.write
    Label { id: title; height: 22; text: row.name; font.pixelSize: 15; font.weight: Font.DemiBold }
    Label { anchors { left: title.right; leftMargin: 12; right: parent.right; baseline: title.baseline } elide: Text.ElideRight; text: row.detail; color: Theme.textDim }
    Label { id: figure; y: 24; height: 44; text: row.value; font.family: Theme.fontTitle; font.pixelSize: 44; color: row.high ? Theme.error : Theme.text }
    Label { id: unit; anchors { left: figure.right; leftMargin: 4; baseline: figure.baseline } text: row.unit; font.pixelSize: 15; color: Theme.textDim }
    Column {
        visible: row.names.length > 0
        anchors { right: parent.right; bottom: figure.bottom }
        Repeater {
            model: row.names
            Row {
                required property string modelData
                required property int index
                anchors.right: parent?.right
                spacing: 6
                Label { height: 18; text: parent.index === 0 ? parent.modelData : parent.modelData + " " + row.second; font.pixelSize: 12; color: Theme.textDim }
                Rectangle { anchors.verticalCenter: parent.verticalCenter; width: 12; height: 3; color: parent.index === 0 ? Theme.accent : Theme.text }
            }
        }
    }
    LiveGraph { id: graph; y: 78; width: parent.width; height: Math.max(20, parent.height - y); times: SystemStats.history.time ?? [] }
}
