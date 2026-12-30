// The "hexagons" change of wallpaper: the new picture is stamped over the old one in hexagon tiles, from the top left
// corner on. Exists only while it plays (see StillWallpaper); the drawing is in assets/shaders/hexagons.frag.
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
    readonly property real tile: Math.min(width, height) / 8         // from the shorter side: alike on upright and very wide screens
    readonly property real pixel: 1 / Screen.devicePixelRatio
    fragmentShader: Paths.url(Quickshell.shellPath("assets/shaders/hexagons.frag.qsb"))
}
