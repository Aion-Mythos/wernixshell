// One reading of the computer: its name and what it means, a large figure, and a wide live graph.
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
    property alias values: graph.values
    property alias others: graph.others
    property alias ceiling: graph.ceiling
    Label { id: title; height: 22; text: row.name; font.pixelSize: 15; font.weight: Font.DemiBold }
    Label { anchors { left: title.right; leftMargin: 12; right: parent.right; baseline: title.baseline } elide: Text.ElideRight; text: row.detail; color: Theme.textDim }
    Label { id: figure; y: 30; height: 48; text: row.value; font.family: Theme.fontTitle; font.pixelSize: 44; color: row.high ? Theme.error : Theme.text }
    Label { anchors { left: figure.right; leftMargin: 4; baseline: figure.baseline } text: row.unit; font.pixelSize: 15; color: Theme.textDim }
    LiveGraph { id: graph; x: 160; y: 30; width: parent.width - x; height: parent.height - y }
}
