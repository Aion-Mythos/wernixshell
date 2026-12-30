// What the Start menu shows while you type: apps and open windows, ranked as in the launcher.
import QtQuick
import qs.components
import qs.services
import qs.modules.launcher

ListView {
    id: list
    property var results: []
    property int current: 0
    signal activated(var item)
    signal hovered(int index)

    model: results
    spacing: 2
    clip: true; boundsBehavior: Flickable.StopAtBounds
    onCurrentChanged: positionViewAtIndex(current, ListView.Contain)
    Label { parent: list; anchors.centerIn: parent; visible: list.count === 0; text: "No results"; color: Theme.textDim; font.pixelSize: 15 }
    delegate: ResultItem {
        required property var modelData
        required property int index
        item: modelData
        width: list.width
        selected: index === list.current
        onActivated: list.activated(item)
        onHovered: list.hovered(index)
    }
}
