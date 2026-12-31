// One wallpaper in a grid: a 16:9 thumbnail. Click to pick it. On hover a star appears (favourite, also the F key), and a
// bin (remove, asks twice), but the bin not on the pictures that ship with the shell.
import QtQuick
import qs.components
import qs.services

Item {
    id: tile
    required property string path
    property string thumb: ""                        // the small picture to show, "" until WallpaperGrid has made it
    readonly property bool isVideo: Wallpapers.isVideo(path)
    property bool current: Wallpapers.current === path          // outlined
    property bool removable: !BundledWallpapers.all.includes(path)
    property bool starrable: true
    signal picked()
    property bool confirmRemove: false               // the bin was clicked once; click again to remove

    height: Math.round(width * 9 / 16)
    activeFocusOnTab: true
    Keys.onReturnPressed: picked()
    Keys.onEnterPressed: picked()
    Keys.onSpacePressed: picked()
    Keys.onPressed: event => {
        if (event.key !== Qt.Key_F || event.modifiers !== Qt.NoModifier || !starrable) return;
        Wallpapers.toggleFavourite(path);
        event.accepted = true;
    }
    Accessible.role: Accessible.Button
    Accessible.name: path.split("/").pop() + (current ? ", selected" : "") + (star.on ? ", favourite" : "")
    Accessible.onPressAction: picked()

    Rectangle {
        anchors.fill: parent
        color: Theme.surfaceHigh
        Image {
            anchors.fill: parent
            source: tile.thumb === "" ? "" : Paths.url(tile.thumb)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            opacity: status === Image.Ready ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(200); easing.type: Theme.ease } }
        }
        Icon { anchors.centerIn: parent; visible: tile.isVideo; text: "play_circle"; size: 34; color: Qt.alpha(Theme.text, 0.85) }

        Rectangle {                                          // hover wash
            anchors.fill: parent
            color: Qt.alpha(Theme.text, hover.hovered ? 0.08 : 0)
            Behavior on color { ColorAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
        }
        WallpaperStar { id: star; x: 8; y: 8; path: tile.path; visible: tile.starrable; near: hover.hovered || tile.activeFocus }
        Rectangle {                                          // the bin, only while hovered
            id: bin
            readonly property bool armed: tile.confirmRemove
            visible: tile.removable
            anchors { top: parent.top; left: star.right; topMargin: 8; leftMargin: 6 }
            width: armed ? 92 : 30; height: 30
            color: armed ? Theme.error : Theme.background
            opacity: hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
            Behavior on width { NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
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
            anchors { left: parent.left; bottom: parent.bottom; right: parent.right; margins: 8; leftMargin: 20 }
            text: tile.path.split("/").pop()
            elide: Text.ElideRight; font.pixelSize: 11
            opacity: hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
        }
        HoverHandler { id: hover }
        TapHandler { onTapped: tile.picked() }
        Rectangle {                                          // outline for the wallpaper in use
            anchors.fill: parent; color: "transparent"
            border { width: 4; color: tile.current ? Theme.accent : "transparent" }
        }
        CutCorners {}
    }
    FocusRing { active: tile.activeFocus; inset: -5 }
    Timer { id: resetConfirm; interval: 2500; onTriggered: tile.confirmRemove = false }
}
