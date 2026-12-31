// The favourites switch in the title block of the wallpaper picker: solid while only favourites are shown.
import QtQuick
import qs.components
import qs.services

Item {
    id: button
    property bool on: false
    signal clicked()

    width: 40; height: 34
    activeFocusOnTab: true
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    Accessible.role: Accessible.CheckBox
    Accessible.name: "Only favourites"
    Accessible.checked: on
    Accessible.onPressAction: clicked()

    CutShape { anchors.fill: parent; bottomRight: 12; fill: button.on ? Theme.textOnAccent : Qt.alpha(Theme.textOnAccent, hover.hovered ? 0.24 : 0.14) }
    Icon { anchors.centerIn: parent; text: "star"; size: 18; color: button.on ? Theme.accent : Theme.textOnAccent }
    Rectangle { visible: button.activeFocus; anchors { fill: parent; margins: -3 } color: "transparent"; border { width: 2; color: Theme.textOnAccent } }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: button.clicked() }
}
