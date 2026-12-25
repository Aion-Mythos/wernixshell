// The covers and synced lyrics of the songs played last, fetched once and then kept in ~/.cache/wernixshell/songs, so that
// they are there at once the next time. Used through Song.qml. Lyrics come from lrclib.net, which is sent only the artist,
// title and length of the track.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../utils/Lyrics.js" as Lyrics

Singleton {
    id: root
    readonly property string folder: Paths.cache + "/songs"
    property var covers: ({})                  // address of a cover -> the file it is kept in
    property var lyrics: ({})                  // key -> { lines: [{ time, text }], failed: no answer, so worth asking again }
    property var kept: ({})                    // key -> the lyrics as text: what is in lyrics.json

    function key(artist, title, length) { return artist + "|" + title + "|" + Math.round(length); }

    // ---- covers
    function wantCover(url) {
        if (!/^https?:/.test(url) || covers[url] || cover.waiting.includes(url)) return;
        cover.waiting = cover.waiting.concat(url);
        cover.next();
    }
    Process {
        id: cover
        property var waiting: []
        property string file: ""
        function next() {
            if (running || waiting.length === 0) return;
            file = root.folder + "/" + Qt.md5(waiting[0]);
            // The 300 used last are kept.
            command = ["sh", "-c", 'mkdir -p "$3" || exit 1\n[ -s "$2" ] && { touch "$2"; exit 0; }\n'
                + 'curl -sfL --proto =http,https --max-time 15 --max-filesize 10000000 -o "$2.part" --url "$1" && mv "$2.part" "$2" || { rm -f "$2.part"; exit 1; }\n'
                + 'ls -t "$3" | grep -xE "[0-9a-f]{32}" | tail -n +301 | while read -r old; do rm -f "$3/$old"; done', "sh", waiting[0], file, root.folder];
            running = true;
        }
        onExited: code => {
            // Could not be kept: shown straight from its address, as it would be without this.
            root.covers = Object.assign({}, root.covers, { [waiting[0]]: code === 0 ? Paths.url(file) : waiting[0] });
            waiting = waiting.slice(1);
            next();
        }
    }

    // ---- lyrics
    function wantLyrics(artist, title, length) {
        const k = key(artist, title, length);
        if ((lyrics[k] && !lyrics[k].failed) || fetch.waiting.some(w => w.key === k)) return;
        if (kept[k]) { know(k, Lyrics.parse(kept[k]), false); return; }
        fetch.waiting = fetch.waiting.concat({ key: k, artist: artist, title: title, length: length });
        fetch.next();
    }
    function know(k, lines, failed) { lyrics = Object.assign({}, lyrics, { [k]: { lines: lines, failed: failed } }); }
    FileView {
        id: store
        path: root.folder + "/lyrics.json"
        blockLoading: true; printErrors: false
    }
    Component.onCompleted: { try { kept = JSON.parse(store.text()) ?? {}; } catch (e) {} }      // none yet, or broken: they are fetched again
    // First exactly this track; when it is not known, or only without times, a search for its plain title.
    Process {
        id: fetch
        property var waiting: []
        property bool searching: false
        function next() { if (!running && waiting.length > 0) ask("get", waiting[0].title, ["-d", "duration=" + Math.round(waiting[0].length)]); }
        function ask(what, name, more) {
            const artist = waiting[0].artist;
            searching = what === "search";
            command = ["curl", "-sf", "--max-time", "10", "-G", "https://lrclib.net/api/" + what,
                "--data-urlencode", "artist_name=" + (searching ? artist.split(/, |;/)[0] : artist), "--data-urlencode", "track_name=" + name, ...more];
            running = true;
        }
        stdout: StdioCollector { id: answer }
        onExited: code => {
            const w = waiting[0];
            let found = "";
            try { const j = JSON.parse(answer.text); found = (searching ? Lyrics.closest(j, w.length) : j.syncedLyrics) ?? ""; } catch (e) {}      // no answer is no lyrics
            const lines = Lyrics.parse(found);
            if (lines.length === 0 && !searching) { ask("search", Lyrics.plain(w.title), []); return; }
            root.know(w.key, lines, code !== 0);
            if (lines.length > 0) {
                const all = Object.assign({}, root.kept, { [w.key]: found });
                for (const old of Object.keys(all).slice(0, -300)) delete all[old];
                root.kept = all;
                store.setText(JSON.stringify(all));
            }
            waiting = waiting.slice(1);
            next();
        }
    }
}
