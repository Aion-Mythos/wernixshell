// Tests a live (video) wallpaper without setting it: plays it silently in a small window and measures what really
// happens: can it play at all, how many frames per second reach the screen, and how much CPU the shell uses.
import QtQuick
import QtMultimedia
import qs.components
import qs.services

Rectangle {
    id: card
    property string cpu: ""                          // shell CPU use, from the page
    readonly property string path: Wallpapers.previewPath
    property int frames: 0
    property real fps: 0                             // frames that reached the screen in the last second
    readonly property real nominal: Number(player.metaData.value(MediaMetaData.VideoFrameRate)) || 0
    readonly property var size: player.metaData.value(MediaMetaData.Resolution)
    readonly property bool failed: player.error !== MediaPlayer.NoError
    // The verdict: failed / still starting / smooth / dropping frames.
    readonly property string verdict: failed ? "Can't play this file" : fps === 0 ? "Starting…"
        : nominal > 0 && fps < nominal * 0.85 ? "Dropping frames" : "Plays smoothly"
    readonly property color verdictColour: failed ? Theme.error : verdict === "Dropping frames" ? Theme.c("warning") : Theme.accent

    visible: path !== ""
    width: parent?.width ?? 400
    height: visible ? 236 : 0
    radius: Theme.radius(20)
    color: Theme.surfaceHigh

    MediaPlayer {
        id: player
        source: card.visible ? "file://" + card.path : ""
        loops: MediaPlayer.Infinite
        videoOutput: out
        audioOutput: AudioOutput { muted: true }          // a test is silent
        onSourceChanged: { card.frames = 0; card.fps = 0; if (source != "") play(); }
    }
    Connections { target: out.videoSink; function onVideoFrameChanged() { card.frames++; } }
    Timer { interval: 1000; running: card.visible; repeat: true; onTriggered: { card.fps = card.frames; card.frames = 0; } }

    Rectangle {
        id: screen
        x: 16; y: 16; width: 340; height: 204; radius: Theme.radius(12); color: "black"; clip: true
        VideoOutput { id: out; anchors.fill: parent; fillMode: VideoOutput.PreserveAspectCrop }
    }
    Column {
        x: 380; y: 20; width: card.width - 380 - 20; spacing: 8
        Row { spacing: 8
            Icon { anchors.verticalCenter: parent.verticalCenter; text: card.failed ? "error" : "play_circle"; color: card.verdictColour; size: 22 }
            Label { anchors.verticalCenter: parent.verticalCenter; text: card.verdict; color: card.verdictColour; font.pixelSize: 17; font.weight: Font.DemiBold } }
        Label { width: parent.width; elide: Text.ElideMiddle; text: card.path.split("/").pop(); color: Theme.textDim; font.pixelSize: 13 }
        Label { width: parent.width; wrapMode: Text.Wrap; visible: card.failed; color: Theme.textDim; font.pixelSize: 13
                text: player.errorString !== "" ? player.errorString : "The video format is not supported. Install qt6-multimedia-ffmpeg." }
        Label { visible: !card.failed; color: Theme.text; font.pixelSize: 13
                text: "Size: " + (card.size && card.size.width ? card.size.width + " × " + card.size.height : "…") }
        Label { visible: !card.failed; color: Theme.text; font.pixelSize: 13
                text: "Frame rate: " + card.fps + " fps shown" + (card.nominal > 0 ? " of " + Math.round(card.nominal) + " in the file" : "") }
        Label { visible: !card.failed && card.cpu !== ""; color: Theme.text; font.pixelSize: 13; text: "Shell CPU use: " + card.cpu }
        Row { spacing: 10; topPadding: 6
            IconChip { icon: "wallpaper"; text: "Use as wallpaper"; accent: true; visible: !card.failed; onClicked: Wallpapers.set(card.path) }
            IconChip { icon: "close"; text: "Close"; onClicked: Wallpapers.previewPath = "" }
        }
    }
}
