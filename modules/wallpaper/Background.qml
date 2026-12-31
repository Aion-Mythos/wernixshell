// The desktop background: one window per monitor on the lowest layer, behind everything.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

Variants {
    model: Quickshell.screens
    PanelWindow {
        required property var modelData
        readonly property string wallpaper: Wallpapers.on(modelData.name)
        screen: modelData
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore            // fill the whole screen, bar or not
        WlrLayershell.layer: WlrLayer.Background
        color: Theme.background                        // shown if there is no wallpaper

        // Loader builds only the component that is needed (image or video).
        Loader {
            anchors.fill: parent
            active: wallpaper !== ""
            source: Wallpapers.isVideo(wallpaper) ? "VideoWallpaper.qml" : "StillWallpaper.qml"
            onLoaded: item.source = Qt.binding(() => wallpaper)
        }
        DesktopClock {}
        DesktopPlayer {}
        DesktopVisualiser {}
    }
}
