// What is playing: finds the music player, follows its position, and gives its cover and (when `wantLyrics` is on) its
// synced lyrics, both kept by the Songs service. Put one in any card that needs it.
// `lines` is [{ time, text }]; `index` is the line being sung right now.
import QtQuick
import Quickshell.Services.Mpris
import qs.services

Item {
    id: song
    property bool wantLyrics: false
    property bool follow: true                 // keep `position` up to date; off while nobody sees it
    visible: false
    property string preferred: ""              // dbus name of the player the user chose (empty: the one playing)
    readonly property var player: Mpris.players.values.find(p => p.dbusName === preferred)
        ?? Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    readonly property int playerCount: Mpris.players.values.length
    // Jump to a place in the track (0..1). Only if the player allows it.
    function seek(fraction) {
        const p = player;
        if (!p || !p.canSeek || !(p.length > 0)) return;
        p.position = Math.max(0, Math.min(1, fraction)) * p.length;
        position = p.position;
    }
    // Switch to the next player when several are open (a browser and a music app, say).
    function cycle() {
        const all = Mpris.players.values;
        if (all.length < 2) return;
        preferred = all[(all.indexOf(player) + 1) % all.length].dbusName;
    }
    property real position: 0                  // seconds into the track
    readonly property string key: wantLyrics && player?.trackTitle ? Songs.key(player.trackArtist, player.trackTitle, player.length) : ""      // the track the lyrics belong to
    readonly property var found: Songs.lyrics[key] ?? null
    readonly property var lines: found?.lines ?? []
    readonly property string status: key === "" || lines.length > 0 ? "" : found ? "none" : "loading"
    readonly property int index: {
        let i = -1;
        for (let k = 0; k < lines.length; k++) { if (lines[k].time <= position + 0.3) i = k; else break; }
        return i;
    }

    readonly property string art: player?.trackArtUrl ?? ""
    readonly property string cover: /^https?:/.test(art) ? Songs.covers[art] ?? "" : art      // the picture to show: kept on this computer, so it is downloaded once
    onArtChanged: Songs.wantCover(art)
    // A player tells the parts of a new track one by one, so wait until they are all there.
    onKeyChanged: if (key !== "") settle.restart()
    Timer { id: settle; interval: 300; onTriggered: if (song.key !== "") Songs.wantLyrics(song.player.trackArtist, song.player.trackTitle, song.player.length) }
    // Follow the playback position (Mpris does not announce it). Slower while paused: only a
    // jump can change something then.
    Timer {
        interval: song.player?.isPlaying ? 400 : 2000; repeat: true; running: song.follow && song.player !== null
        onTriggered: {
            if (song.player.positionSupported) { song.player.positionChanged(); song.position = song.player.position; }
        }
    }
}
