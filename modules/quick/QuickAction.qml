// One small icon button on the selected Quick row (open containing folder, copy path, close window...). `focused` is the
// keyboard focus from Tab (the button then turns solid); it reports hovering so the row can name the action in its
// subtitle. `ink` and `under` are the row's text and background colours.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: button
    property string icon
    property bool focused: false
    property color ink: Theme.text
    property color under: Theme.background
    signal triggered()
    signal hoverChanged(bool over)

    width: 36; height: 36
    radius: Theme.radius(8)
    color: focused ? ink : Qt.alpha(ink, area.containsMouse ? 0.24 : 0.12)

    Icon { anchors.centerIn: parent; text: button.icon; size: 18; color: button.focused ? button.under : button.ink }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        onContainsMouseChanged: button.hoverChanged(containsMouse)
        onClicked: button.triggered()
    }
}
