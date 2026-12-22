// The background of the lock screen: the desktop wallpaper, a picture of your own, or the plain theme colour (with a
// faint accent glow), then blur, dim, a vignette and film grain on top. The blur and dim come in while the screen locks
// (`enter`), grow a little when the password field opens (`reveal`) and clear while it unlocks (`leave`).
// Grain is a tiny tiled noise picture (assets/grain.png); it also hides colour banding in smooth wallpapers.
import QtQuick
import QtQuick.Effects
import Quickshell
import qs.config
import qs.services

Item {
    id: bg
    property real reveal: 0
    property real enter: 1
    property real leave: 0
    property string artUrl: ""                     // album art to show instead of the picture (see LockMedia)

    readonly property string path: Settings.lock.bgSource === "image" && Settings.lock.bgImage !== "" ? Settings.lock.bgImage
        : Settings.lock.bgSource === "wallpaper" && Wallpapers.current !== "" && !Wallpapers.isVideo(Wallpapers.current) ? Wallpapers.current : ""
    readonly property string url: artUrl !== "" ? artUrl : path !== "" ? "file://" + path : ""
    // How far the effects have come: in with the lock-in (when it is a blur animation), out with the unlock.
    readonly property real k: (Settings.lock.enterAnim === "blur" ? enter : 1) * (1 - leave)

    Rectangle { anchors.fill: parent; color: Theme.background }
    Rectangle {                                    // the plain-colour look: a soft glow of the accent colour
        anchors.fill: parent
        visible: bg.url === ""
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.alpha(Theme.accent, 0.10) }
            GradientStop { position: 0.6; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.alpha(Theme.accent2, 0.06) }
        }
    }
    Image {
        cache: bg.artUrl === ""                         // album art stays out of the cache, see ScallopCover.qml
        id: wall
        anchors.fill: parent
        source: bg.url
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(1920, 1080)
        asynchronous: true
        visible: false
    }
    MultiEffect {
        anchors.fill: parent; source: wall; visible: wall.status === Image.Ready
        blurEnabled: true; blurMax: 64
        blur: Math.max(Settings.lock.bgBlur, bg.artUrl !== "" ? 0.85 : 0) * (0.4 + 0.6 * bg.reveal) * bg.k
    }
    Rectangle {                                    // dim
        anchors.fill: parent; color: Theme.background
        opacity: bg.url === "" ? 0 : Settings.lock.bgDim * (0.6 + 0.4 * bg.reveal) * bg.k
    }
    Rectangle {                                    // vignette: darker toward the edges
        anchors.fill: parent
        opacity: bg.k
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.30) }
            GradientStop { position: 0.5; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.40) }
        }
    }
    Image {                                        // grain
        anchors.fill: parent
        visible: Settings.lock.bgGrain > 0.001
        source: Quickshell.shellPath("assets/grain.png")
        fillMode: Image.Tile
        opacity: Settings.lock.bgGrain
        smooth: false
    }
}
