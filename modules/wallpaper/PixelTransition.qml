// The "pixels" change of wallpaper: the picture breaks up into blocks that grow, turn into the new one and shrink again.
// Exists only while it plays (see StillWallpaper); the drawing is in assets/shaders/pixels.frag.
import QtQuick
import Quickshell
import qs.services

ShaderEffect {
    required property Item oldLayer
    required property Item newLayer
    property real progress: 0

    // Captures of the layers as they stand, whatever the fit. Drawn again only when a layer changes.
    property var oldPicture: ShaderEffectSource { sourceItem: oldLayer }
    property var newPicture: ShaderEffectSource { sourceItem: newLayer }
    readonly property size size: Qt.size(width, height)
    readonly property real pixel: 1 / Screen.devicePixelRatio
    // The biggest block is near a twelfth of the shorter side, in whole screen pixels.
    readonly property real steps: Math.max(1, Math.round(Math.log2(Math.min(width, height) / pixel / 12)))
    fragmentShader: Paths.url(Quickshell.shellPath("assets/shaders/pixels.frag.qsb"))
}
