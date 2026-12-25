// Hover popup for the now-playing widget: the cover, the track, how far it is and the controls.
import QtQuick
import qs.components
import qs.modules.dashboard
import qs.services

Column {
    id: col
    spacing: 14
    width: 280
    Song { id: song }
    CutCover { width: parent.width; height: width; source: song.player?.trackArtUrl ?? "" }
    Column {
        width: parent.width
        spacing: 2
        Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; font.pixelSize: 18; font.weight: Font.DemiBold; text: song.player?.trackTitle || (song.player ? "Unknown title" : "Nothing playing") }
        Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; color: Theme.textDim; visible: text !== ""; text: song.player?.trackArtist ?? "" }
    }
    SolidBar { visible: song.player !== null; width: parent.width; height: 12; value: song.position / Math.max(1, song.player?.length ?? 1) }
    MediaControls { visible: song.player !== null; player: song.player }
}
