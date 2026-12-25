// A thick flat bar that shows how much there is (0..1): the charge, the place in a song.
import QtQuick
import qs.components
import qs.services

Item {
    id: bar
    property real value: 0
    property color fill: Theme.accent
    height: 20
    CutShape { anchors.fill: parent; fill: Theme.surfaceHigh; bottomRight: 8 }
    Item {
        width: parent.width * Math.max(0, Math.min(1, bar.value)); height: parent.height
        clip: true
        CutShape { width: bar.width; height: bar.height; fill: bar.fill; bottomRight: 8 }
    }
}
