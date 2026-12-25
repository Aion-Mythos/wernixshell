// The strip behind the whole bar: the accent colour for rail and frame; for slate the surface colour, with an accent
// line on the side that faces the desktop.
import QtQuick
import qs.config
import qs.services

Rectangle {
    readonly property bool slate: Settings.bar.style === "slate"
    color: Theme.barFill
    Rectangle {
        visible: parent.slate
        width: Theme.barVertical ? 2 : parent.width; height: Theme.barVertical ? parent.height : 2
        x: Theme.barPosition === "left" ? parent.width - width : 0
        y: Theme.barVertical || Theme.barAtBottom ? 0 : parent.height - height
        color: Theme.accent
    }
}
