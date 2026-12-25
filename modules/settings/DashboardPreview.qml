// A small live picture of the dashboard for its page: the real board (modules/dashboard/Board.qml) over your wallpaper.
import QtQuick
import qs.components
import qs.modules.dashboard
import qs.services

Item {
    id: root
    Rectangle {
        anchors.fill: parent
        color: Theme.surfaceHigh; clip: true
        Image {
            anchors.fill: parent
            source: Wallpapers.current !== "" && !Wallpapers.isVideo(Wallpapers.current) ? Paths.url(Wallpapers.current) : ""
            fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(480, 270); asynchronous: true
        }
        Rectangle { anchors.fill: parent; color: Theme.panel }
        Item {                                                    // the miniature screen, shrunk to fit
            width: 1868; height: 1080
            scale: Math.max(root.width / width, root.height / height); transformOrigin: Item.TopLeft
            enabled: false                                        // only a picture: clicks do nothing
            Board { anchors { fill: parent; margins: 32 } }
        }
    }
    CutCorners {}
}
