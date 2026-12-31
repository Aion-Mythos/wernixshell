// The wallpaper of light mode and the one of dark mode, side by side above the grid of Settings > Wallpapers. The selected
// one is what a click in the grid changes. It starts on the mode in use, and follows it.
import QtQuick
import qs.components
import qs.services

Item {
    id: pair
    property string picking: Wallpapers.mode         // "light" or "dark"
    property string screen: ""                       // whose pair, "" while the screens share one
    required property WallpaperGrid thumbs           // makes the small pictures
    readonly property var shown: ["light", "dark"].map(m => Wallpapers.chosen(m, screen))
    readonly property string other: picking === "light" ? "dark" : "light"

    width: parent?.width ?? 400
    height: hint.y + hint.height + 8

    Connections { target: Wallpapers; function onModeChanged() { pair.picking = Wallpapers.mode; } }

    Row {
        id: row
        y: 16
        spacing: 16
        Repeater {
            model: ["light", "dark"]
            Column {
                id: side
                required property string modelData
                required property int index
                readonly property bool inUse: Wallpapers.mode === modelData
                readonly property string own: pair.shown[index]              // "" when this mode has none yet
                readonly property string title: modelData === "light" ? "Light" : "Dark"
                spacing: 8

                WallpaperTile {
                    id: tile
                    width: 200
                    path: side.own !== "" ? side.own : Wallpapers.on(pair.screen)
                    thumb: pair.thumbs.thumbOf(path)
                    current: pair.picking === side.modelData
                    removable: false; starrable: false
                    opacity: side.own !== "" || current ? 1 : 0.45
                    onPicked: pair.picking = side.modelData

                    Accessible.role: Accessible.RadioButton
                    Accessible.name: side.title + " mode" + (side.inUse ? ", in use" : "")
                    Accessible.checked: current
                }
                Row {
                    spacing: 6
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: side.modelData === "light" ? "sunny" : "clear_night"; size: 18; color: tile.current ? Theme.accent : Theme.textDim }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: side.title; font.pixelSize: 13 }
                    Label { anchors.verticalCenter: parent.verticalCenter; visible: side.inUse; text: "In use"; color: Theme.textDim; font.pixelSize: 13 }
                }
            }
        }
    }
    Label {
        id: hint
        y: row.y + row.height + 12
        width: parent.width
        wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 13
        text: pair.picking === Wallpapers.mode ? "Pick a wallpaper below for " + pair.picking + " mode, the one in use."
            : "Pick a wallpaper below for " + pair.picking + " mode. " + (Wallpapers.chosen(pair.picking, pair.screen) === "" ? "Until then it starts with the one of " + pair.other + " mode."
                                                                         : "It comes up when the mode changes.")
    }
}
