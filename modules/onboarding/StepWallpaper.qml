// Wizard step 3: pick a wallpaper from your wallpaper folder and the ones that come with Wernix.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    id: step
    readonly property var pictures: BundledWallpapers.files.concat(Wallpapers.images)

    Label { anchors.centerIn: parent; visible: step.pictures.length === 0; width: 400; horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap
            text: "No wallpapers yet. Put pictures in " + Settings.wallpaper.dir + " and pick one in Settings > Wallpaper & style."
            color: Theme.textDim; font.pixelSize: 14 }
    Flickable {
        anchors.fill: parent
        visible: step.pictures.length > 0
        contentHeight: grid.height + 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        Flow {
            id: grid
            width: parent.width; spacing: 12
            Repeater {
                model: step.pictures
                Choice {
                    id: tile
                    required property string modelData
                    width: (grid.width - 24) / 3; height: width * 9 / 16
                    selected: Wallpapers.current === modelData
                    onClicked: Wallpapers.set(modelData)
                    Image { anchors { fill: parent; margins: 3 } source: "file://" + tile.modelData; sourceSize: Qt.size(360, 203); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                }
            }
        }
    }
}
