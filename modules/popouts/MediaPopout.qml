// Hover popup for the now-playing widget: cover, track, progress and controls.
import QtQuick
import qs.components
import qs.modules.dashboard
import qs.services

Column {
    id: col
    spacing: 10
    width: 240
    Song { id: song }
    ScallopCover { anchors.horizontalCenter: parent.horizontalCenter; width: 150; height: 150; source: song.player?.trackArtUrl ?? "" }
    Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.pixelSize: 15; font.weight: Font.Medium; text: song.player?.trackTitle ?? "" }
    Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; color: Theme.textDim; font.pixelSize: 12; text: song.player?.trackArtist ?? "" }
    WavySlider { width: parent.width; value: song.position / Math.max(1, song.player?.length ?? 1) }
    MediaControls { anchors.horizontalCenter: parent.horizontalCenter; player: song.player }
}
