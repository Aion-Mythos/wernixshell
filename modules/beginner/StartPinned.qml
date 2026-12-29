// A grid of apps in the Start menu.
import QtQuick
import qs.modules.launcher

GridView {
    id: grid
    property var apps: []
    property int current: 0
    readonly property int columns: Math.max(1, Math.floor(width / 100))
    signal activated(var item)
    signal hovered(int index)

    model: apps
    cellWidth: width / columns; cellHeight: 124
    clip: true; boundsBehavior: Flickable.StopAtBounds
    onCurrentChanged: positionViewAtIndex(current, GridView.Contain)
    delegate: AppTile {
        required property var modelData
        required property int index
        item: modelData
        width: grid.cellWidth
        selected: index === grid.current
        onActivated: grid.activated(item)
        onHovered: grid.hovered(index)
    }
}
