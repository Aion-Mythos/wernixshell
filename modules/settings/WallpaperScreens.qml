// The screens that are plugged in, each with its wallpaper and in its own proportions, above the grid of Settings >
// Wallpapers. The selected one is what a click in the grid changes. It starts on the screen this window is on.
import QtQuick
import Quickshell
import qs.config
import qs.components
import qs.services

Item {
    id: root
    required property WallpaperGrid thumbs           // makes the small pictures
    property string chosen: ""                       // the one that was clicked
    readonly property var names: ScreenWallpapers.plugged.map(s => s.name)
    readonly property string here: QsWindow.window?.screen?.name ?? ""
    readonly property string picking: names.includes(chosen) ? chosen : names.includes(here) ? here : ScreenWallpapers.mainName

    width: parent?.width ?? 400
    height: hint.y + Math.max(hint.height, mainButton.visible ? mainButton.height : 0) + 8

    Flow {
        id: row
        y: 16
        width: parent.width
        spacing: 16
        Repeater {
            model: ScriptModel { values: root.names }
            Column {
                id: side
                required property string modelData
                readonly property var screen: Quickshell.screens.find(s => s.name === modelData) ?? null
                readonly property bool main: ScreenWallpapers.mainName === modelData
                spacing: 8

                WallpaperTile {
                    id: tile
                    height: 112
                    width: Math.max(64, Math.min(300, Math.round(height * (side.screen ? side.screen.width / side.screen.height : 16 / 9))))
                    path: Wallpapers.on(side.modelData)
                    thumb: root.thumbs.thumbOf(path)
                    current: root.picking === side.modelData
                    removable: false; starrable: false
                    onPicked: root.chosen = side.modelData

                    Accessible.role: Accessible.RadioButton
                    Accessible.name: "Screen " + side.modelData + (side.main ? ", the main one" : "")
                    Accessible.checked: current
                }
                Row {
                    spacing: 6
                    Icon { anchors.verticalCenter: parent.verticalCenter; text: "monitor"; size: 18; color: tile.current ? Theme.accent : Theme.textDim }
                    Label { anchors.verticalCenter: parent.verticalCenter; text: side.modelData; font.pixelSize: 13 }
                    Label { anchors.verticalCenter: parent.verticalCenter; visible: side.main; text: "Main"; color: Theme.textDim; font.pixelSize: 13 }
                }
            }
        }
    }
    Label {
        id: hint
        y: row.y + row.height + 12
        width: parent.width - (mainButton.visible ? mainButton.width + 16 : 0)
        wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 13
        text: (Settings.wallpaper.separate ? "" : "Pick a wallpaper below for " + root.picking + ". ") + "The Dynamic theme and the login screen go by the main screen."
    }
    SettingsButton {
        id: mainButton
        anchors { right: parent.right; top: hint.top }
        visible: root.picking !== "" && root.picking !== ScreenWallpapers.mainName
        text: "Make it the main screen"
        onClicked: ScreenWallpapers.setMain(root.picking)
    }
}
