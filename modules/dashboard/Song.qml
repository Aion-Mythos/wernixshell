// What is playing: finds the music player, follows its position, and (when `wantLyrics` is on) fetches synced lyrics
// from lrclib.net. Only the artist, title and length of the track are sent. Put one in any card that needs it.
// `lines` is [{ time, text }]; `index` is the line being sung right now.
import QtQuick
import Quickshell.Io
import Quickshell.Services.Mpris
import "../../utils/Lyrics.js" as Lyrics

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
    property var lines: []
    property string status: ""                 // "" | "loading" | "none"
    property real position: 0                  // seconds into the track
    property string key: ""                    // the track the lyrics belong to
    readonly property int index: {
        let i = -1;
        for (let k = 0; k < lines.length; k++) { if (lines[k].time <= position + 0.3) i = k; else break; }
        return i;
    }

    function load() {
        if (fetch.running) return;             // the timer asks again, so a quick skip never shows the last track's lyrics
        const p = player;
        const k = p ? p.trackArtist + "|" + p.trackTitle : "";
        if (k === key) return;
        key = k; lines = [];
        if (!p || !p.trackTitle) { status = ""; return; }
        status = "loading";
        fetch.ask("get", p.trackTitle, ["-d", "duration=" + Math.round(p.length)]);
    }
    // First exactly this track; when it is not known, or only without times, a search for its plain title.
    Process {
        id: fetch
        property bool searching: false
        property string artist: ""
        property string title: ""
        property real length: 0
        function ask(what, name, more) {
            searching = what === "search";
            if (!searching) { artist = song.player.trackArtist; title = name; length = song.player.length; }
            command = ["curl", "-sf", "--max-time", "10", "-G", "https://lrclib.net/api/" + what,
                "--data-urlencode", "artist_name=" + (searching ? artist.split(/, |;/)[0] : artist), "--data-urlencode", "track_name=" + name, ...more];
            running = true;
        }
        stdout: StdioCollector { id: answer }
        onExited: {
            let found = "";
            try { const j = JSON.parse(answer.text); found = searching ? Lyrics.closest(j, length) : j.syncedLyrics ?? ""; } catch (e) {}      // no answer is no lyrics
            const lines = Lyrics.parse(found);
            if (lines.length === 0 && !searching) { ask("search", Lyrics.plain(title), []); return; }
            song.lines = lines;
            song.status = lines.length ? "" : "none";
        }
    }
    // Follow the playback position (Mpris does not announce it) and look for a new track. Slower while paused: only a
    // jump or a new track can change something then.
    Timer {
        interval: song.player?.isPlaying ? 400 : 2000; repeat: true; running: song.follow && song.player !== null
        onTriggered: {
            if (song.wantLyrics) song.load();
            if (song.player.positionSupported) { song.player.positionChanged(); song.position = song.player.position; }
        }
    }
    onPlayerChanged: if (wantLyrics) load()
    Component.onCompleted: if (wantLyrics) load()
}
