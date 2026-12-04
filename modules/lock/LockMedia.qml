// "Now playing" card for the lock screen: title, artist and the play, previous and next buttons. Shown only while a
// player is open (always in the Settings preview, with made-up text). Controlling playback needs no password.
import QtQuick
import qs.components
import qs.config
import qs.modules.dashboard
import qs.services

LockTile {
    id: card
    property bool preview: false
    readonly property bool has: preview || song.player !== null
    visible: Settings.lock.widgetMedia && has
    width: 420; height: 120; radius: 30; tintAmount: 0.18
    Song { id: song }

    Icon { id: note; x: 22; anchors.verticalCenter: parent.verticalCenter; text: "music_note"; size: 30; color: Theme.accent }
    Column {
        anchors { left: note.right; leftMargin: 14; right: parent.right; rightMargin: 150; verticalCenter: parent.verticalCenter }
        spacing: 2
        Label { width: parent.width; elide: Text.ElideRight; font.family: Theme.fontSub; font.weight: Font.Medium; font.pixelSize: 19
                text: card.preview ? "Slow Light" : song.player?.trackTitle ?? "" }
        Label { width: parent.width; elide: Text.ElideRight; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 14
                text: card.preview ? "Wernix Ensemble" : song.player?.trackArtist ?? "" }
    }
    MediaControls { anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter } scale: 0.62; transformOrigin: Item.Right
                    player: card.preview ? null : song.player }
}
