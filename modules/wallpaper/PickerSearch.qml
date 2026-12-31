// The search field in the title block of the wallpaper picker. It has the keyboard while the picker is open; the picker gets
// the keys that move and choose (`keyed`) before the field does.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: box
    property alias text: input.text
    signal keyed(var event)
    function focusInput() { input.forceActiveFocus(); }

    height: 34
    color: Qt.alpha(Theme.textOnAccent, 0.14)
    Rectangle { visible: input.activeFocus; anchors { left: parent.left; right: parent.right; bottom: parent.bottom } height: 3; color: Theme.textOnAccent }

    Icon { id: glass; x: 8; anchors.verticalCenter: parent.verticalCenter; text: "search"; size: 18; color: Theme.textOnAccent }
    TextInput {
        id: input
        anchors { left: glass.right; leftMargin: 6; right: clear.left; rightMargin: 4; verticalCenter: parent.verticalCenter }
        color: Theme.textOnAccent; font.family: Theme.font; font.pixelSize: 13
        selectionColor: Theme.textOnAccent; selectedTextColor: Theme.accent
        clip: true
        activeFocusOnTab: true
        Accessible.role: Accessible.EditableText
        Accessible.name: "Search wallpapers"
        Keys.onPressed: event => box.keyed(event)
        Label { visible: !input.text; text: "Search"; color: Theme.textOnAccent }
    }
    Icon {
        id: clear
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        visible: input.text !== ""
        text: "close"; size: 18; color: Theme.textOnAccent
        MouseArea { anchors { fill: parent; margins: -8 } cursorShape: Qt.PointingHandCursor; onClicked: input.text = "" }
    }
}
