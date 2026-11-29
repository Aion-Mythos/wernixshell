// Music tile for the Dash tab: scalloped cover, title, artist and play controls, in the third tone.
import QtQuick
import qs.components
import qs.services

Tile {
    id: card
    tone: Theme.c("tertiaryContainer"); ink: Theme.c("onTertiaryContainer")
    Song { id: song }
    readonly property var player: song.player
    Column {
        width: parent.width; spacing: 10
        ScallopCover { anchors.horizontalCenter: parent.horizontalCenter; width: parent.width; height: width; source: card.player?.trackArtUrl ?? "" }
        Column {
            width: parent.width
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.family: Theme.fontSerif; font.pixelSize: 24; color: card.ink
                    text: card.player ? (card.player.trackTitle || "Unknown track") : "Nothing playing" }
            Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.family: Theme.fontScript; font.italic: true; font.pixelSize: 14; color: Qt.alpha(card.ink, 0.75)
                    text: card.player ? (card.player.trackArtist || card.player.identity) : "Start music in any player" }
        }
        MediaControls { anchors.horizontalCenter: parent.horizontalCenter; player: card.player; ink: card.ink; visible: card.player !== null }
    }
}
