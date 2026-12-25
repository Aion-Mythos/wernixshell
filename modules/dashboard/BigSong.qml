// The song that is playing: a large cover, its name, the controls, and the lyrics that follow it when there are any.
import QtQuick
import qs.components
import qs.modules.dashboard
import qs.services

FocusScope {
    id: view
    required property Song song
    readonly property var player: song.player
    readonly property bool lyrical: song.wantLyrics && height > 480 && ((song.lines?.length ?? 0) > 0 || song.status === "loading")      // its place is kept while they are looked up
    Component.onCompleted: Qt.callLater(() => controls.focusPlay())          // Space plays and pauses at once

    CutCover { id: cover; width: Math.min(parent.width, (parent.height - 216) * (view.lyrical ? 0.55 : 1)); height: width; Behavior on width { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
               cut: width / 7; source: view.player?.trackArtUrl ?? "" }
    Column {
        id: words
        anchors { top: cover.bottom; topMargin: 24 }
        width: parent.width
        Label { width: parent.width; height: 52; elide: Text.ElideRight; textFormat: Text.PlainText; text: view.player?.trackTitle ?? ""; font.family: Theme.fontTitle; font.pixelSize: text.length > 20 ? 28 : 44; verticalAlignment: Text.AlignBottom }
        Label { width: parent.width; height: 32; elide: Text.ElideRight; textFormat: Text.PlainText; text: view.player?.trackArtist || view.player?.identity || ""; font.pixelSize: 22; color: Theme.textDim }
    }
    MediaControls { id: controls; anchors { top: words.bottom; topMargin: 24 } player: view.player }
    WavySlider { anchors { left: controls.right; leftMargin: 28; right: parent.right; verticalCenter: controls.verticalCenter }
                 value: view.song.position / Math.max(1, view.player?.length ?? 1); seekable: view.player?.canSeek ?? false; onSeeked: f => view.song.seek(f) }
    LyricsView { visible: view.lyrical; anchors { top: controls.bottom; topMargin: 20; bottom: parent.bottom } width: parent.width
                 lines: view.song.lines; current: view.song.index; loading: view.song.status === "loading"
                 onPicked: time => view.song.seek(time / Math.max(1, view.player?.length ?? 1)) }
    Label { visible: view.song.wantLyrics && view.song.status === "none" && y + height < parent.height; anchors { top: controls.bottom; topMargin: 20 } text: "No lyrics found for this song"; font.pixelSize: 15; color: Theme.textDim }
}
