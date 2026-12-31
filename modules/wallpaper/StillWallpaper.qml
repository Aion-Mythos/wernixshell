// Shows an image and plays the transition of Settings > Wallpapers when `source` changes.
// Two layers take turns: the new picture loads into the hidden one, and once it is ready the transition runs from one to
// the other. What to do next is decided in utils/WallpaperSwap.js. Outside a transition there is only the image itself.
import QtQuick
import qs.config
import qs.services
import "../../utils/WallpaperSwap.js" as Swap

Item {
    id: root
    property string source
    property bool showA: true                       // which layer is on screen; the other is hidden, or coming in
    property bool running: false
    property string effect: "none"                  // the transition that is running
    property real progress: 0
    property int corner: 0                          // where the hexagons of the running transition started
    readonly property bool shaded: running && effect !== "fade"
    readonly property bool software: GraphicsInfo.api === GraphicsInfo.Software

    // fill = crop to cover, fit = whole image inside, stretch = distort to fill, centre = natural size in the middle,
    // tile = repeat at natural size.
    readonly property int fillMode: Settings.wallpaper.fill === "fit" ? Image.PreserveAspectFit
                                  : Settings.wallpaper.fill === "stretch" ? Image.Stretch
                                  : Settings.wallpaper.fill === "centre" ? Image.Pad
                                  : Settings.wallpaper.fill === "tile" ? Image.Tile
                                  : Image.PreserveAspectCrop
    readonly property bool naturalSize: fillMode === Image.Pad || fillMode === Image.Tile

    // The shader draws both layers itself, so they hide under it.
    WallpaperLayer {
        id: a
        fillMode: root.fillMode; naturalSize: root.naturalSize
        visible: root.running ? !root.shaded : root.showA
        opacity: !root.running ? 1 : root.showA ? 1 - root.progress : root.progress
        onStatusChanged: root.step(false)
    }
    WallpaperLayer {
        id: b
        fillMode: root.fillMode; naturalSize: root.naturalSize
        visible: root.running ? !root.shaded : !root.showA
        opacity: !root.running ? 1 : root.showA ? root.progress : 1 - root.progress
        onStatusChanged: root.step(false)
    }
    Loader {
        id: shader
        anchors.fill: parent
        active: root.shaded
        sourceComponent: root.effect === "ascii" ? ascii : hexagons
    }
    Component { id: hexagons; HexTransition { from: root.corner; oldLayer: root.showA ? a : b; newLayer: root.showA ? b : a; progress: root.progress } }
    Component { id: ascii; AsciiTransition { oldLayer: root.showA ? a : b; newLayer: root.showA ? b : a; progress: root.progress } }

    NumberAnimation { id: play; target: root; property: "progress"; to: 1; onFinished: root.swap() }

    onSourceChanged: step(true)

    // `fresh`: a picture was asked for just now, rather than a layer having changed.
    function step(fresh) {
        const front = showA ? a : b, back = showA ? b : a;
        const what = Swap.next({ wanted: source, front: front.path, back: back.path, running: running, fresh: fresh,
                                 ready: back.status === Image.Ready, failed: back.status === Image.Error });
        if (what === "load") {
            if (back.path === source) back.path = "";           // it failed before: try again
            back.path = source;
            if (back.status !== Image.Loading) step(false);     // another screen has it loaded: no signal comes
        } else if (what === "show") swap();
        else if (what === "start") start();
        else if (what === "hurry" && play.duration > Theme.dur(200)) run(Math.min(Theme.dur(200), play.duration * (1 - progress)), Easing.Linear);
    }
    function start() {
        effect = Swap.effect(Settings.wallpaper.transition, software, Settings.appearance.animations);
        if (effect === "none") return swap();
        progress = 0;
        corner = Wallpapers.corner;
        running = true;
        if (effect === "fade") run(Theme.dur(320), Easing.InOutQuad);
        else run(Theme.dur(effect === "ascii" ? 1600 : 800), Easing.Linear);
    }
    function run(ms, easing) {
        play.stop();
        play.from = progress; play.duration = ms; play.easing.type = easing;
        play.start();
    }
    function swap() {
        showA = !showA;
        running = false;
        progress = 0;
        step(false);                                            // something newer may be waiting
    }
}
