// One small icon button on the selected Quick row (open containing folder, copy path, close window...). `focused` is the
// keyboard focus from Tab; it reports hovering so the row can name the action in its subtitle.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: button
    property string icon
    property bool focused: false
    signal triggered()
    signal hoverChanged(bool over)

    width: 30; height: 30
    radius: Theme.radius(8)
    color: focused ? Qt.alpha(Theme.accent, 0.20) : area.containsMouse ? Qt.alpha(Theme.text, 0.12) : "transparent"
    border { width: focused ? 1.5 : 0; color: Theme.accent }
    Behavior on color { ColorAnimation { duration: Theme.dur(80) } }

    Icon { anchors.centerIn: parent; text: button.icon; size: 18; color: button.focused ? Theme.accent : Theme.text }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onContainsMouseChanged: button.hoverChanged(containsMouse)
        onClicked: button.triggered()
    }
}
