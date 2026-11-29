// One image layer of the crossfade (see StillWallpaper). It fades its own opacity whenever that changes.
import QtQuick

Image {
    anchors.fill: parent
    asynchronous: true                              // load off the UI thread
    property bool naturalSize: false                // centre / tile need the real picture size
    sourceSize: naturalSize ? Qt.size(0, 0) : Qt.size(width, height)   // otherwise decode at screen size, not full photo size
    Behavior on opacity { NumberAnimation { duration: 400; easing.type: Easing.InOutQuad } }
}
