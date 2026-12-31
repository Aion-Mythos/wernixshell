// The "circle" change of wallpaper: the new picture opens in a circle that grows from the pointer, or from the wallpaper
// button (see Wallpapers.origin). Exists only while it plays (see StillWallpaper); the drawing is in assets/shaders/circle.frag.
import QtQuick
import Quickshell
import qs.services

ShaderEffect {
    required property point origin
    required property Item oldLayer
    required property Item newLayer
    property real progress: 0

    // Captures of the layers as they stand, whatever the fit. Drawn again only when a layer changes.
    property var oldPicture: ShaderEffectSource { sourceItem: oldLayer }
    property var newPicture: ShaderEffectSource { sourceItem: newLayer }
    readonly property size size: Qt.size(width, height)
    readonly property real rim: Math.min(width, height) / 7           // from the shorter side: alike on upright and very wide screens
    readonly property real pixel: 1 / Screen.devicePixelRatio
    fragmentShader: Paths.url(Quickshell.shellPath("assets/shaders/circle.frag.qsb"))
}
