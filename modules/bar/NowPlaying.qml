// The song that is playing (only its icon in a vertical bar). Rest the pointer on it for the cover and the controls,
// click to pause or go on, scroll for the previous or next one. Off by default: Settings > Bar.
import QtQuick
import qs.components
import qs.config
import qs.modules.dashboard
import qs.services

BarButton {
    id: button
    visible: Settings.bar.media && song.player !== null && song.player.trackTitle !== ""
    onClicked: song.player.togglePlaying()
    onHoveredChanged: if (hovered) PopoutState.hoverEnter("media", button); else PopoutState.hoverLeave()
    property int turned: 0                       // a touchpad sends many small steps: one notch is 120
    onWheel: event => {
        turned += event.angleDelta.y;
        if (Math.abs(turned) < 120) return;
        if (turned > 0 && song.player.canGoPrevious) song.player.previous();
        else if (turned < 0 && song.player.canGoNext) song.player.next();
        turned = 0;
    }
    Song { id: song; follow: false }
    Icon { anchors.verticalCenter: parent.verticalCenter; text: song.player?.isPlaying ? "music_note" : "play_arrow" }
    Label { visible: !Theme.barVertical; anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 12
            width: Math.min(implicitWidth, 180); elide: Text.ElideRight; textFormat: Text.PlainText
            text: [song.player?.trackTitle, song.player?.trackArtist].filter(t => t).join(" \u2022 ") }
}
