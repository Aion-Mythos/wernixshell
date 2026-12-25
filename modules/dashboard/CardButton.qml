// A button on the dashboard: an icon and a word. Tab reaches it, Enter or Space presses it.
import QtQuick
import qs.components
import qs.services

Pill {
    id: button
    property string icon
    property string text
    signal pressed()
    readonly property color own: activeFocus ? Theme.textOnAccent : Theme.text
    implicitHeight: 40; padding: 14
    color: activeFocus ? Theme.accent : Theme.surfaceHigh
    activeFocusOnTab: true
    Keys.onReturnPressed: pressed()
    Keys.onEnterPressed: pressed()
    Keys.onSpacePressed: pressed()
    onClicked: pressed()
    Icon { anchors.verticalCenter: parent.verticalCenter; text: button.icon; color: button.own }
    Label { anchors.verticalCenter: parent.verticalCenter; text: button.text; color: button.own }
}
