// Above the grid of Settings > Wallpapers: a search field for file names, and a switch to the favourites.
import QtQuick
import qs.components
import qs.services

Item {
    id: filter
    readonly property alias query: box.text
    property bool starred: false

    width: parent?.width ?? 400
    height: 56

    TextBox {
        id: box
        anchors { left: parent.left; right: stars.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        height: 34
        placeholder: "Search your wallpapers"
        // Escape empties the field first; then it means what it means in the rest of the window.
        Keys.onShortcutOverride: event => event.accepted = event.key === Qt.Key_Escape && text !== ""
        Keys.onEscapePressed: event => { if (text !== "") text = ""; else event.accepted = false; }
        Icon {
            anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
            visible: box.text !== ""
            text: "close"; size: 18; color: Theme.textDim
            MouseArea { anchors { fill: parent; margins: -6 } cursorShape: Qt.PointingHandCursor; onClicked: box.text = "" }
        }
    }
    SettingsButton {
        id: stars
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        icon: "star"; text: "Favourites"
        kind: filter.starred ? "primary" : "normal"
        Accessible.role: Accessible.CheckBox
        Accessible.checked: filter.starred
        onClicked: filter.starred = !filter.starred
    }
}
