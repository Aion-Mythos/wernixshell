// The small grey heading above a group of tiles.
import QtQuick
import qs.components
import qs.services

Label {
    width: parent?.width ?? 400
    leftPadding: 8
    topPadding: 8
    color: Theme.textDim
    font.pixelSize: 13
    font.weight: Font.Medium
    elide: Text.ElideRight
}
