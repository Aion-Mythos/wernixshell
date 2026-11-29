// A Material Symbols glyph. The font turns the ligature text (e.g. "wifi") into an icon.
import QtQuick
import qs.services

Text {
    property int size: 18
    color: Theme.text
    font.family: Theme.fontIcons
    font.pixelSize: size
    verticalAlignment: Text.AlignVCenter
}
