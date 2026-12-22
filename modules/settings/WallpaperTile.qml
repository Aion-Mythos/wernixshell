// One wallpaper in a grid: a 16:9 thumbnail. Click to use it. On hover a bin appears (remove, asks twice), but not on
// the pictures that ship with the shell.
import QtQuick
import Quickshell.Widgets
import qs.components
import qs.services

Item {
    id: tile
    required property string path
    property string thumb: ""                        // the small picture to show, "" until WallpaperGrid has made it
    readonly property bool isVideo: Wallpapers.isVideo(path)
    readonly property bool current: Wallpapers.current === path
    property bool confirmRemove: false               // the bin was clicked once; click again to remove

    height: Math.round(width * 9 / 16)

    ClippingRectangle {
        anchors.fill: parent
        radius: Theme.radius(14)
        color: Theme.surfaceHigh
        Image {
            anchors.fill: parent
            source: tile.thumb === "" ? "" : "file://" + tile.thumb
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
        Rectangle {                                          // the bin, only while hovered
            id: bin
            readonly property bool armed: tile.confirmRemove
            visible: !BundledWallpapers.all.includes(tile.path)
            anchors { top: parent.top; right: parent.right; margins: 8 }
            width: armed ? 92 : 30; height: 30; radius: Theme.radius(15)
            color: armed ? Theme.error : Theme.background
            opacity: hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(120) } }
            Behavior on width { NumberAnimation { duration: Theme.dur(120) } }
            Row {
                anchors.centerIn: parent
                spacing: 4
                Icon { text: "delete"; size: 18; color: bin.armed ? Theme.textOnAccent : Theme.textDim }
                Label { visible: bin.armed; text: "Remove?"; font.pixelSize: 12; color: Theme.textOnAccent }
            }
            TapHandler {
                onTapped: {
                    if (tile.confirmRemove) Wallpapers.remove(tile.path);
                    else { tile.confirmRemove = true; resetConfirm.restart(); }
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
