// The slanted mark of the control panel: behind the icon of a switch that is on, and the filled part of a slider.
import QtQuick
import qs.services

Rectangle {
    readonly property real slant: 0.46        // sideways for each pixel up
    color: Theme.accent
    antialiasing: true
    transform: Matrix4x4 { matrix: Qt.matrix4x4(1, -slant, 0, slant * height / 2, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1) }
}
