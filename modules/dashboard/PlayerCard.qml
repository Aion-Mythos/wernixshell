// The music on the dashboard: the cover with the title on it, the controls, and the lyrics that follow the song. Without synced
// lyrics the cover takes their place. With the keyboard on it Space plays and pauses, Shift with the left or right arrow jumps
// 5 seconds.
import QtQuick
import Quickshell.Services.Mpris
import qs.components
import qs.services

Item {
    id: card
    property bool lyrics: true
    Song { id: song; wantLyrics: card.lyrics }
    readonly property var player: song.player
    // While they are being looked up the lyrics keep their place, so nothing jumps for the usual song.
    readonly property bool lyrical: lyrics && player !== null && ((song.lines?.length ?? 0) > 0 || song.status === "loading")
    readonly property int bars: !player ? 0 : 16 + play.height + (players.visible ? players.height + 12 : 0)
    function focusInput() { controls.focusPlay(); }
    function jump(seconds) { if (player?.length > 0) song.seek((song.position + seconds) / player.length); }
    Keys.onPressed: e => {
        if (!(e.modifiers & Qt.ShiftModifier) || (e.key !== Qt.Key_Left && e.key !== Qt.Key_Right)) return;
        jump(e.key === Qt.Key_Left ? -5 : 5);
        e.accepted = true;
    }

    CutCover {
        id: cover
        width: parent.width; height: Math.round((card.height - card.bars) * (card.lyrical ? 0.6 : 1))
        cut: 48; source: card.player?.trackArtUrl ?? ""
    }
    CutShape {      // the title, a solid block on the corner of the cover
        anchors.bottom: cover.bottom
        width: words.width + 28 + words.x; height: words.height + 14; topRight: 24
        fill: Theme.background
        Column {
            id: words
            x: card.player ? 0 : 28; y: 14; spacing: 2
            width: Math.min(cover.width - 90, Math.max(title.implicitWidth, artist.implicitWidth))
            Label { id: title; width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight; textFormat: Text.PlainText; lineHeight: 1
                    font.family: Theme.fontTitle; font.pixelSize: text.length > 20 || card.width < 500 ? 28 : 44
                    text: !card.player ? "Nothing playing" : card.player.trackTitle || "Unknown track" }
            Label { id: artist; width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; font.pixelSize: 15; color: Theme.textDim
                    text: !card.player ? "Play something in a music app or a browser tab" : [card.player.trackArtist || card.player.identity, card.player.trackAlbum].filter(t => t).join(", ") }
        }
    }

    Item {
        id: play
        visible: card.player !== null
        y: cover.height + 16; width: parent.width; height: 64
        MediaControls { id: controls; player: card.player }
        WavySlider { id: wave; anchors { left: controls.right; leftMargin: 24; right: parent.right } y: 14; value: song.position / Math.max(1, card.player?.length ?? 1)
                     seekable: card.player?.canSeek ?? false; onSeeked: f => song.seek(f) }
        Item {
            anchors { left: wave.left; right: wave.right }
            y: 40; height: 16
            function mmss(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }
            Label { text: parent.mmss(wave.dragging ? wave.dragValue * (card.player?.length ?? 0) : song.position) }
            Label { anchors.right: parent.right; text: parent.mmss(card.player?.length ?? 0); color: Theme.textDim }
        }
    }
    // Several players: choose which one this shows and controls.
    Flickable {
        id: players
        visible: song.playerCount > 1
        y: play.y + play.height + 12; width: parent.width; height: choice.height
        contentWidth: choice.width; clip: true
        boundsBehavior: Flickable.StopAtBounds
        Segmented {
            id: choice
            options: Mpris.players.values.map(p => ({ value: p.dbusName, label: p.identity }))
            current: card.player?.dbusName
            onPicked: value => song.preferred = value
        }
    }
    LyricsView {
        visible: card.lyrical
        anchors.bottom: parent.bottom
        width: parent.width; height: card.height - cover.height - card.bars - 12
        lines: song.lines; current: song.index; loading: song.status === "loading"
    }
}
