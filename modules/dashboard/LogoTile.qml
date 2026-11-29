// The Wernix mark in a tile of its own, under the music player. Its rings turn while music plays and pause with it.
import QtQuick
import qs.components
import qs.services

Tile {
    id: tile
    tone: Theme.surfaceHigh; ink: Theme.text; pad: 12
    Song { id: song }
    WernixMark {
        anchors.centerIn: parent
        size: Math.min(parent.width, parent.height)
        ring: tile.ink; core: Theme.accent
        spinning: song.player?.isPlaying ?? false
    }
}
