// The "ascii" change of wallpaper: the new picture forms out of characters in its own colours, denser and denser, then
// sharpens. Exists only while it plays (see StillWallpaper); the drawing is in assets/shaders/ascii.frag.
import QtQuick
import Quickshell
import qs.services

ShaderEffect {
    id: fx
    required property Item oldLayer
    required property Item newLayer
    property real progress: 0

    // Captures of the layers as they stand, whatever the fit. Drawn again only when a layer changes.
    property var oldPicture: ShaderEffectSource { sourceItem: fx.oldLayer }
    property var newPicture: ShaderEffectSource { sourceItem: fx.newLayer }
    property var glyphs: ShaderEffectSource { sourceItem: row }

    readonly property string ramp: " .:-=+*#%@"                      // from empty to dense
    readonly property real count: ramp.length                           // real: the shader reads it as a float
    readonly property size size: Qt.size(width, height)
    // From the shorter side, and whole screen pixels where the scale is a whole number, so the characters stay crisp.
    readonly property real ratio: Screen.devicePixelRatio
    readonly property real cellHeight: Math.max(8, Math.round(Math.min(width, height) * ratio / 48)) / ratio
    readonly property size cell: Qt.size(Math.round(cellHeight * ratio * 0.6) / ratio, cellHeight)
    fragmentShader: Paths.url(Quickshell.shellPath("assets/shaders/ascii.frag.qsb"))

    // The characters side by side, one per cell. The monospace font is loaded from the start (services/BundledFonts.qml).
    Item {
        id: row
        width: fx.count * fx.cell.width; height: fx.cell.height
        visible: false
        Repeater {
            model: fx.count
            Item {
                required property int index
                x: index * fx.cell.width                         // not a Row: that skips what is hidden
                width: fx.cell.width; height: fx.cell.height
                clip: true
                Text {
                    anchors.centerIn: parent
                    text: fx.ramp[parent.index]
                    textFormat: Text.PlainText
                    color: "white"
                    font { family: Theme.fontMono; pixelSize: fx.cellHeight; weight: Font.Bold }
                }
            }
        }
    }
}
