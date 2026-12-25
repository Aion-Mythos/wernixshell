// One group of the bar: its children in a row, or in a column when the bar is vertical. In the blocks and blade styles it
// is a solid block joined to the screen edge, with the corners that face the desktop cut. In the others BarBacking is behind it.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    id: island
    default property alias content: grid.data
    property int padding: 6
    property alias spacing: grid.spacing
    property bool first: false              // at the left or top end of the screen: that corner stays square
    property bool last: false               // at the right or bottom end
    readonly property bool vertical: Theme.barVertical
    width: vertical ? 36 : grid.implicitWidth + padding * 2
    height: vertical ? grid.implicitHeight + padding * 2 : 36

    CutShape {
        visible: ["blocks", "blade"].includes(Settings.bar.style)
        anchors.fill: parent
        fill: Theme.barFill
        readonly property string edge: Theme.barPosition
        readonly property int start: island.first ? 0 : 12
        readonly property int end: island.last ? 0 : 12
        topLeft: edge === "right" || Theme.barAtBottom ? start : 0
        topRight: edge === "left" ? start : Theme.barAtBottom ? end : 0
        bottomLeft: edge === "right" ? end : edge === "top" ? start : 0
        bottomRight: edge === "left" || edge === "top" ? end : 0
    }
    Grid {
        id: grid
        anchors.centerIn: parent
        rows: island.vertical ? -1 : 1; columns: island.vertical ? 1 : -1
        horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    }
}
