// Bar button that toggles the wallpaper picker.
import QtQuick
import qs.components
import qs.services

Pill {
    padding: 6
    Icon { text: "wallpaper"; color: Wallpapers.pickerOpen ? Theme.accent : Theme.text }
    onClicked: Wallpapers.pickerOpen = !Wallpapers.pickerOpen
}
