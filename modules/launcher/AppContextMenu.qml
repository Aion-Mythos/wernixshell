// Small menu for one app: launch, favourite, hide, open its .desktop file's folder.
// It only reports the choice (`picked`); the panel does the work.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: menu
    property bool isFavourite: false
    signal picked(string action)        // "launch" | "favourite" | "hide" | "location"

    width: 270
    height: col.implicitHeight + 12
    radius: Theme.radius(12)
    color: SettingsState.popoverFill
    border { width: 1; color: Theme.outline }

    Column {
        id: col
        anchors { fill: parent; margins: 6 }
        Repeater {
            model: [
                { action: "launch", icon: "play_arrow", text: "Launch", hint: "Enter" },
                { action: "favourite", icon: menu.isFavourite ? "star_half" : "star", text: menu.isFavourite ? "Remove from favourites" : "Add to favourites", hint: "Ctrl+F" },
                { action: "hide", icon: "visibility_off", text: "Hide from launcher", hint: "Ctrl+H" },
                { action: "location", icon: "folder_open", text: "Open file location", hint: "Ctrl+O" }
            ]
            Rectangle {
                id: item
                required property var modelData
                width: col.width; height: 36; radius: Theme.radius(8)
                color: hover.hovered ? Qt.alpha(Theme.text, 0.08) : "transparent"
                Row {
                    anchors { fill: parent; leftMargin: 8 }
                    spacing: 10
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: item.modelData.icon; size: 18; color: Theme.textDim }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: item.modelData.text; width: 150; elide: Text.ElideRight; font.pixelSize: 13 }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: item.modelData.hint; color: Theme.textDim; font.pixelSize: 11 }
                }
                HoverHandler { id: hover }
                MouseArea { anchors.fill: parent; onClicked: menu.picked(item.modelData.action) }
            }
        }
    }
}
