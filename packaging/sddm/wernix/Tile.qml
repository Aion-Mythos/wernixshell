// A rounded glass tile with character: a tint that fades from the top, a tinted rim and, optionally, the hexagon
// watermark at the right. Put content inside like in any Rectangle.
import QtQuick

Rectangle {
    id: tile
    property color ink: "#E4EAEE"
    property color tint: "#9EB9CB"
    property real tintAmount: 0.22
    property bool watermark: false
    radius: 44
    gradient: Gradient {
        GradientStop { position: 0.0; color: Qt.rgba(tile.tint.r, tile.tint.g, tile.tint.b, tile.tintAmount) }
        GradientStop { position: 1.0; color: Qt.rgba(tile.ink.r, tile.ink.g, tile.ink.b, 0.05) }
    }
    border.width: 1; border.color: Qt.rgba(tile.tint.r, tile.tint.g, tile.tint.b, 0.32)
    HexWatermark { visible: tile.watermark; anchors { right: parent.right; rightMargin: tile.height * 0.1; verticalCenter: parent.verticalCenter }
                   size: tile.height * 0.72; line: Qt.rgba(tile.tint.r, tile.tint.g, tile.tint.b, 0.16) }
}
