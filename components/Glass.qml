// A glass tile: a tinted shape with a faint light rim and a soft sheen at the top, the look shared by the dashboard
// tiles, the bar islands, notifications and the launcher. Put content inside like in any Rectangle.
import QtQuick
import qs.services

Rectangle {
    id: glass
    property color tone: Theme.surface
    property real glassLevel: 0.85                  // 1 = solid, lower = more see-through
    color: Qt.alpha(tone, glassLevel * Theme.opacity)
    border { width: 1; color: Qt.alpha(Theme.text, 0.10) }
    Rectangle {
        anchors { fill: parent; margins: 1 }
        radius: Math.max(0, glass.radius - 1)
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.alpha(Theme.text, 0.07) }
            GradientStop { position: 0.5; color: "transparent" }
        }
    }
}
