// One of the two image layers of the wallpaper (see StillWallpaper).
import QtQuick
import qs.services

Image {
    property string path: ""
    source: path === "" ? "" : Paths.url(path)
    anchors.fill: parent
    asynchronous: true                              // load off the UI thread
    property bool naturalSize: false                // centre / tile need the real picture size
    sourceSize: naturalSize ? Qt.size(0, 0) : Qt.size(width, height)   // otherwise decode at screen size, not full photo size
}
