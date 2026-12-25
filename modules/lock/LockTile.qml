// A tile of the lock screen, with two cut corners: see-through, or a solid accent block (`solid`). Put content inside.
import QtQuick
import qs.components
import qs.services

CutShape {
    property real cut: 28
    property bool solid: false
    fill: solid ? Theme.accent : Theme.surfaceHigh
    topRight: cut; bottomLeft: cut
}
