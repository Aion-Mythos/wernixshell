// Controls for the live wallpaper that is playing right now: a seek bar with the time, previous / pause / next video,
// restart and a random video. Seeking waits for the mouse button to be let go, so the video does not stutter while you drag.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.services

ConnectedRect {
    id: card
    visible: Wallpapers.isVideo(Wallpapers.current)
    width: parent?.width ?? 400
    height: visible ? 150 : 0

    property bool dragging: false
    property real dragValue: 0
    readonly property real fraction: Wallpapers.videoDuration > 0 ? Wallpapers.videoPosition / Wallpapers.videoDuration : 0
    function mmss(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }

    Label { x: 16; y: 14; width: parent.width - 32; elide: Text.ElideMiddle; text: Wallpapers.current.split("/").pop(); font.pixelSize: 14 }
    Slider {
        x: 12; y: 40; width: parent.width - 24
        value: card.dragging ? card.dragValue : card.fraction
        onMoved: v => { card.dragging = true; card.dragValue = v; }
        onReleased: { Wallpapers.seekRequested(card.dragValue); card.dragging = false; }
    }
    Label { x: 16; y: 66; text: card.mmss(card.dragging ? card.dragValue * Wallpapers.videoDuration : Wallpapers.videoPosition); color: Theme.textDim; font.family: Theme.fontMono; font.pixelSize: 12 }
    Label { anchors.right: parent.right; anchors.rightMargin: 16; y: 66; text: card.mmss(Wallpapers.videoDuration); color: Theme.textDim; font.family: Theme.fontMono; font.pixelSize: 12 }
    Row {
        anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
        spacing: 8
        IconChip { icon: "skip_previous"; text: "Previous"; onClicked: Wallpapers.stepVideo(-1) }
        IconChip { icon: Settings.wallpaper.videoPaused ? "play_arrow" : "pause"; text: Settings.wallpaper.videoPaused ? "Play" : "Pause"; accent: true
                   onClicked: Settings.set("wallpaper", "videoPaused", !Settings.wallpaper.videoPaused) }
        IconChip { icon: "skip_next"; text: "Next"; onClicked: Wallpapers.stepVideo(1) }
        IconChip { icon: "replay"; text: "Restart"; onClicked: Wallpapers.restartRequested() }
        IconChip { icon: "shuffle"; text: "Random"; onClicked: Wallpapers.randomVideo() }
    }
}
