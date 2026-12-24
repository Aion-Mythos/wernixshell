// Shows an image and crossfades when `source` changes.
// Two Images take turns: the new picture loads into the hidden one, and once it is ready the
// two swap opacity (animated). Nothing is reloaded, so there is no flicker.
import QtQuick
import qs.config
import qs.services

Item {
    id: root
    property string source
    property bool showA: true

    // fill = crop to cover, fit = whole image inside, stretch = distort to fill, centre = natural size in the middle,
    // tile = repeat at natural size.
    readonly property int fillMode: Settings.wallpaper.fill === "fit" ? Image.PreserveAspectFit
                                  : Settings.wallpaper.fill === "stretch" ? Image.Stretch
                                  : Settings.wallpaper.fill === "centre" ? Image.Pad
                                  : Settings.wallpaper.fill === "tile" ? Image.Tile
                                  : Image.PreserveAspectCrop
    readonly property bool naturalSize: fillMode === Image.Pad || fillMode === Image.Tile

    WallpaperLayer { id: a; fillMode: root.fillMode; naturalSize: root.naturalSize; opacity: root.showA ? 1 : 0; onStatusChanged: root.flip(a) }
    WallpaperLayer { id: b; fillMode: root.fillMode; naturalSize: root.naturalSize; opacity: root.showA ? 0 : 1; onStatusChanged: root.flip(b) }

    // The layer that is currently hidden receives the new source.
    onSourceChanged: if (source !== "") (showA ? b : a).source = Paths.url(source)

    // When the hidden layer finishes loading, make it the visible one.
    function flip(layer) {
        if (layer.status === Image.Ready && layer === (showA ? b : a)) showA = !showA;
    }
}
