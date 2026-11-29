// A wrapping grid of wallpaper tiles for a list of file paths.
import QtQuick

Item {
    id: grid
    property var paths: []
    readonly property int columns: Math.max(2, Math.floor(width / 200))
    readonly property real cellWidth: (width - (columns - 1) * 12) / columns

    width: parent?.width ?? 400
    height: flow.height

    Flow {
        id: flow
        width: parent.width
        spacing: 12
        Repeater {
            model: grid.paths
            WallpaperTile { required property string modelData; path: modelData; width: grid.cellWidth }
        }
    }
}
