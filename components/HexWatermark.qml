// Three nested hexagon outlines, a big faint echo of the Wernix mark for the back of a tile.
import QtQuick
import qs.services

Item {
    id: wm
    property real size: 200
    property color line: Qt.alpha(Theme.accent, 0.16)
    width: size * 0.866 + 4; height: size + 4
    Repeater {
        model: 3
        Hex { required property int index; anchors.centerIn: parent; size: wm.size * (1 - index * 0.27); fill: "transparent"; line: wm.line; lineWidth: 2; rotation: index * 9 }
    }
}
