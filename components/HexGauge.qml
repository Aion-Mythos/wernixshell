// A hexagon that fills from the bottom as `value` goes from 0 to 1.
import QtQuick
import qs.services

Item {
    id: gauge
    property real size: 20
    property real value: 0
    property color track: Theme.surfaceHigh
    property color colour: Theme.accent
    readonly property real shown: Math.max(0, Math.min(1, value))
    implicitWidth: back.width; implicitHeight: back.height
    Hex { id: back; size: gauge.size; fill: gauge.track }
    Item {
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
        height: back.height * gauge.shown
        clip: true
        Hex { anchors.bottom: parent.bottom; size: gauge.size; fill: gauge.colour }
    }
}
