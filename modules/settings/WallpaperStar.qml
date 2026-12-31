// The star of a wallpaper tile: solid while the wallpaper is a favourite, else only there while the pointer or the keyboard
// is at the tile (`near`).
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: star
    required property string path
    property bool near: false
    readonly property bool on: Wallpapers.isFavourite(path)

    width: 30; height: 30
    color: on ? Theme.accent : Theme.background
    opacity: on || near ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
    Accessible.role: Accessible.CheckBox
    Accessible.name: "Favourite"
    Accessible.checked: on
    Accessible.onPressAction: Wallpapers.toggleFavourite(path)

    Icon { anchors.centerIn: parent; text: "star"; size: 18; color: star.on ? Theme.textOnAccent : mouse.containsMouse ? Theme.text : Theme.textDim }
    MouseArea { id: mouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Wallpapers.toggleFavourite(star.path) }
}
