// A rounded glass tile with character for the lock card: a tint that fades from the top, a tinted rim and, optionally,
// the hexagon watermark at the right. Put content inside like in any Rectangle.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: tile
    property color tint: Theme.accent
    property real tintAmount: 0.22
    property bool watermark: false
    gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.alpha(tile.tint, tile.tintAmount) }
        GradientStop { position: 1.0; color: Qt.alpha(Theme.text, 0.05) }
    }
    border { width: 1; color: Qt.alpha(tile.tint, 0.32) }
    HexWatermark { visible: tile.watermark; anchors { right: parent.right; rightMargin: tile.height * 0.1; verticalCenter: parent.verticalCenter }
                   size: tile.height * 0.72; line: Qt.alpha(tile.tint, 0.16) }
}
