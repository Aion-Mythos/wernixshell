// Looping video wallpaper. Speed, sound, volume, fit, dimming and pausing come from the wallpaper settings
// (see services/Wallpapers.qml); the Live wallpapers page can seek and restart it.
import QtQuick
import QtMultimedia
import qs.config
import qs.services

Item {
    id: root
    property string source
    readonly property bool paused: Wallpapers.videoShouldPause

    MediaPlayer {
        id: player
        // The path arrives just after creation, so guard the empty case and start playing once it is set.
        source: root.source ? "file://" + root.source : ""
        loops: MediaPlayer.Infinite
        playbackRate: Settings.wallpaper.videoSpeed
        videoOutput: out
        audioOutput: AudioOutput { muted: Settings.wallpaper.videoMuted; volume: Settings.wallpaper.videoVolume }
        onSourceChanged: if (source != "" && !root.paused) play()
    }
    // Pause keeps the last frame on screen and stops decoding, which is what saves power.
    onPausedChanged: if (player.source != "") { if (paused) player.pause(); else player.play(); }

    // Report where the video is (about twice a second) and obey seek / restart from the settings page.
    Timer {
        interval: 500; repeat: true; running: player.source != ""
        onTriggered: { Wallpapers.videoPosition = player.position / 1000; Wallpapers.videoDuration = player.duration / 1000; }
    }
    Connections {
        target: Wallpapers
        function onSeekRequested(f) { if (player.seekable) player.position = f * player.duration; }
        function onRestartRequested() { if (player.seekable) player.position = 0; }
    }

    VideoOutput {
        id: out
        anchors.fill: parent
        fillMode: Settings.wallpaper.videoFill === "fit" ? VideoOutput.PreserveAspectFit
                : Settings.wallpaper.videoFill === "stretch" ? VideoOutput.Stretch : VideoOutput.PreserveAspectCrop
    }
    Rectangle { anchors.fill: parent; color: "black"; opacity: Settings.wallpaper.videoDim }       // darkens a bright video so icons and text stay readable
}
