// A small bar graph of recent CPU use.
import QtQuick
import qs.services

Row {
    id: graph
    property var values: []
    height: 90
    spacing: 3
    Repeater {
        model: 40
        Item {
            required property int index
            readonly property real v: graph.values[graph.values.length - 40 + index] ?? 0
            width: (graph.width - 39 * 3) / 40; height: graph.height
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; radius: width / 2
                        height: Math.max(3, parent.height * parent.v); color: Qt.alpha(Theme.accent, 0.35 + 0.65 * parent.v) }
        }
    }
}
