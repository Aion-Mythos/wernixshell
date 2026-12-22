// A small picture of the bar for the Bar page: the real bar (modules/bar/BarContent.qml) on a miniature desktop, so it
// follows the position, style and size at once and always matches.
import QtQuick
import qs.components
import qs.modules.bar
import qs.services

Item {
    id: root
    implicitWidth: 480; implicitHeight: 270

    Rectangle {
        id: frame
        anchors.fill: parent
        radius: Theme.radius(14); color: Theme.surfaceHigh; clip: true
        Image {
            anchors.fill: parent
            source: Wallpapers.current !== "" && !Wallpapers.isVideo(Wallpapers.current) ? "file://" + Wallpapers.current : ""
            fillMode: Image.PreserveAspectCrop; sourceSize: Qt.size(960, 540); asynchronous: true
        }
        Rectangle { anchors.fill: parent; color: Theme.background; opacity: 0.35 }

        Item {                                                    // the miniature screen: 1200 x 675, shrunk to fit
            id: screen
            width: 1200; height: 675
            scale: frame.width / 1200
            transformOrigin: Item.TopLeft

            BarContent {
                enabled: false                                    // only a picture: clicks do nothing
                x: Theme.barPosition === "right" ? screen.width - width : 0
                y: !Theme.barVertical && Theme.barAtBottom ? screen.height - height : 0
                width: Theme.barVertical ? Theme.barHeight : screen.width
                height: Theme.barVertical ? screen.height : Theme.barHeight
            }
        }
    }
    Rectangle { anchors.fill: parent; radius: Theme.radius(14); color: "transparent"; border { width: 1; color: Qt.alpha(Theme.text, 0.18) } }
}
