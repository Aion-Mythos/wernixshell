// Themed text. Use this instead of raw Text so colours/sizes stay consistent.
import QtQuick
import qs.services

Text {
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: 13
    verticalAlignment: Text.AlignVCenter
}
