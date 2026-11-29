// What is playing: finds the music player, follows its position, and (when `wantLyrics` is on) fetches synced lyrics
// from lrclib.net. Only the artist, title and length of the track are sent. Put one in any card that needs it.
// `lines` is [{ time, text }]; `index` is the line being sung right now.
import QtQuick
import Quickshell.Io
import Quickshell.Services.Mpris

Item {
    id: song
    property bool wantLyrics: false
    visible: false
    readonly property var player: Mpris.players.values.find(p => p.isPlaying) ?? Mpris.players.values[0] ?? null
    property var lines: []
    property string status: ""                 // "" | "loading" | "none"
    property real position: 0                  // seconds into the track
    property string key: ""                    // the track the lyrics belong to
    readonly property int index: {
        let i = -1;
        for (let k = 0; k < lines.length; k++) { if (lines[k].time <= position + 0.3) i = k; else break; }
        return i;
    }

    function parse(lrc) {
        const out = [];
        for (const line of lrc.split("\n")) {
            const m = line.match(/^\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)$/);
            if (m) out.push({ time: parseInt(m[1]) * 60 + parseFloat(m[2]), text: m[3] });
        }
        return out;
    }
    function load() {
        const p = player;
        const k = p ? p.trackArtist + "|" + p.trackTitle : "";
        if (k === key) return;
        key = k; lines = [];
        if (!p || !p.trackTitle) { status = ""; return; }
        status = "loading";
        fetch.command = ["curl", "-sf", "--max-time", "10", "-G", "https://lrclib.net/api/get",
            "--data-urlencode", "artist_name=" + p.trackArtist, "--data-urlencode", "track_name=" + p.trackTitle,
            "-d", "duration=" + Math.round(p.length)];
        fetch.running = true;
    }
    Process {
        id: fetch
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const j = JSON.parse(text);
                    song.lines = song.parse(j.syncedLyrics ?? "");
                    song.status = song.lines.length ? "" : "none";
                } catch (e) { song.status = "none"; }
            }
        }
    }
    // Follow the playback position (Mpris does not announce it) and look for a new track.
    Timer {
        interval: 400; repeat: true; running: song.player !== null
        onTriggered: {
            if (song.wantLyrics) song.load();
            if (song.player.positionSupported) { song.player.positionChanged(); song.position = song.player.position; }
        }
    }
    onPlayerChanged: if (wantLyrics) load()
    Component.onCompleted: if (wantLyrics) load()
}
