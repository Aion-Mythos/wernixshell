// One wallpaper in a grid: a 16:9 thumbnail. Click to use it. On hover a test button (videos), a star (favourite) and a bin (remove, asks twice)
// appear. A video has no picture of its own, so its first frame is made with ffmpeg and cached.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import qs.components
import qs.services

Item {
    id: tile
    required property string path
    readonly property bool isVideo: Wallpapers.isVideo(path)
    readonly property bool current: Wallpapers.current === path
    property bool confirmRemove: false               // the bin was clicked once; click again to remove

    height: Math.round(width * 9 / 16)

    // Cached first frame for videos: ~/.cache/wernixshell/thumbs/<md5 of the path>.jpg
    readonly property string thumb: Paths.cache + "/thumbs/" + Qt.md5(path) + ".jpg"
    property bool thumbReady: false
    Process {
        running: tile.isVideo
        command: ["sh", "-c", 'mkdir -p "$(dirname "$2")"; [ -f "$2" ] || ffmpeg -y -loglevel error -ss 1 -i "$1" -frames:v 1 -vf scale=480:-1 "$2"', "sh", tile.path, tile.thumb]
        onExited: tile.thumbReady = true
    }

    ClippingRectangle {
        anchors.fill: parent
        radius: Theme.radius(14)
        color: Theme.surfaceHigh
        Image {
            anchors.fill: parent
            source: tile.isVideo ? (tile.thumbReady ? "file://" + tile.thumb : "") : "file://" + tile.path
            sourceSize: Qt.size(480, 270)                    // small decode: these are only thumbnails
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
        }
        Icon { anchors.centerIn: parent; visible: tile.isVideo; text: "play_circle"; size: 34; color: Qt.alpha(Theme.text, 0.85) }

        Rectangle {                                          // hover wash
            anchors.fill: parent
            color: Qt.alpha(Theme.text, hover.hovered ? 0.08 : 0)
            Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
        }
        Row {                                                // star and bin, only while hovered
            anchors { top: parent.top; right: parent.right; margins: 8 }
            spacing: 6
            opacity: hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(120) } }
            Repeater {
                model: tile.isVideo ? [{ id: "play" }, { id: "star" }, { id: "bin" }] : [{ id: "star" }, { id: "bin" }]
                Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool armed: modelData.id === "bin" && tile.confirmRemove
                    width: armed ? 92 : 30; height: 30; radius: Theme.radius(15)
                    color: armed ? Theme.error : Theme.background
                    Behavior on width { NumberAnimation { duration: Theme.dur(120) } }
                    Row {
                        anchors.centerIn: parent
                        spacing: 4
                        Icon { text: chip.modelData.id === "play" ? "science" : chip.modelData.id === "star" ? (Wallpapers.isFavourite(tile.path) ? "star" : "star_outline") : "delete"
                               size: 18; color: chip.modelData.id !== "bin" ? Theme.accent : chip.armed ? Theme.onAccent : Theme.textDim }
                        Label { visible: chip.armed; text: "Remove?"; font.pixelSize: 12; color: Theme.onAccent }
                    }
                    TapHandler {
                        onTapped: {
                            if (chip.modelData.id === "play") Wallpapers.previewPath = tile.path;       // test it, do not set it
                            else if (chip.modelData.id === "star") Wallpapers.toggleFavourite(tile.path);
                            else if (tile.confirmRemove) Wallpapers.remove(tile.path);
                            else { tile.confirmRemove = true; resetConfirm.restart(); }
                        }
                    }
                }
            }
        }
        Label {                                              // file name, only while hovered
            anchors { left: parent.left; bottom: parent.bottom; right: parent.right; margins: 8 }
            text: tile.path.split("/").pop()
            elide: Text.ElideRight; font.pixelSize: 11
            opacity: hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(120) } }
        }
        HoverHandler { id: hover }
        TapHandler { onTapped: Wallpapers.set(tile.path) }
        Rectangle {                                          // outline for the wallpaper in use
            anchors.fill: parent; radius: Theme.radius(14); color: "transparent"
            border { width: 3; color: tile.current ? Theme.accent : "transparent" }
            Behavior on border.color { ColorAnimation { duration: Theme.dur(150) } }
        }
    }
    Timer { id: resetConfirm; interval: 2500; onTriggered: tile.confirmRemove = false }
}
