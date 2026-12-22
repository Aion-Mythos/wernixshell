// The music player as one row: cover, title and artist, the controls, and the Wernix mark, whose rings turn while
// music plays and pause with it.
import QtQuick
import qs.components
import qs.services

Item {
    id: row
    Song { id: song }
    readonly property var player: song.player
    ScallopCover { id: cover; width: parent.height; height: width; source: row.player?.trackArtUrl ?? "" }
    Column {
        anchors { left: cover.right; leftMargin: 18; right: controls.visible ? controls.left : logo.left; rightMargin: 18; verticalCenter: parent.verticalCenter }
        spacing: 2
        Label { width: parent.width; elide: Text.ElideRight; font.family: Theme.fontSerif; font.pixelSize: 22
                text: row.player ? (row.player.trackTitle || "Unknown track") : "Nothing playing" }
        Label { width: parent.width; elide: Text.ElideRight; color: Theme.textDim; font.family: Theme.fontScript; font.italic: true; font.pixelSize: 14
                text: row.player ? (row.player.trackArtist || row.player.identity) : "Start music in any player" }
    }
    MediaControls { id: controls; anchors { right: logo.left; rightMargin: 28; verticalCenter: parent.verticalCenter } player: row.player; visible: row.player !== null }
    WernixMark { id: logo; anchors { right: parent.right; verticalCenter: parent.verticalCenter } size: 64; spinning: row.player?.isPlaying ?? false }
}
