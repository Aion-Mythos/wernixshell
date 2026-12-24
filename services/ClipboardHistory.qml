// Clipboard history: what cliphist has stored (text and pictures), read on demand. The Clipboard panel (Super+V) and
// Quick both use it. cliphist itself is fed by `wl-paste --watch cliphist store` in your Hyprland config.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services

Singleton {
    id: history
    property var entries: []                       // [{ id, text, isImage, thumb }]
    property string query: ""
    readonly property string thumbDir: Paths.cache + "/clipboard"
    readonly property var matching: entries.filter(e => query === "" || e.text.toLowerCase().includes(query.toLowerCase()))
    property int thumbsReady: 0                    // bumps when picture thumbnails were (re)made, so images reload

    // Read the history again (each time a panel that shows it opens).
    function refresh() { list.running = true; prune.running = true; }
    // Delete the pictures of entries that are no longer in the history (cliphist also drops old ones by itself).
    Process {
        id: prune
        command: ["sh", "-c", 'cd "$1" 2>/dev/null && ids=$(cliphist list) && ids=$(printf %s "$ids" | cut -f1) && for f in *.png; do printf "%s\\n" "$ids" | grep -qxF "${f%.png}" || rm -f -- "$f"; done', "sh", history.thumbDir]
    }

    Process {
        id: list
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = [];
                for (const line of text.split("\n")) {
                    const m = line.match(/^(\d+)\t(.*)$/);
                    if (!m) continue;
                    const img = m[2].match(/^\[\[ binary data (.*) \]\]$/);
                    out.push({ id: m[1], text: img ? "Picture: " + img[1] : m[2], isImage: img !== null, thumb: img ? history.thumbDir + "/" + m[1] + ".png" : "" });
                    if (out.length >= 80) break;
                }
                history.entries = out;
                // Make a small file for each picture so it can be shown.
                const ids = out.filter(e => e.isImage).slice(0, 16).map(e => e.id);
                if (ids.length) {
                    thumbs.command = ["sh", "-c", 'd="$1"; shift; mkdir -p "$d"; for id in "$@"; do [ -s "$d/$id.png" ] || cliphist decode "$id" > "$d/$id.png"; done', "sh", history.thumbDir].concat(ids);
                    thumbs.running = true;
                }
            }
        }
    }
    Process { id: thumbs; onExited: history.thumbsReady++ }

    function copy(id) { Quickshell.execDetached(["sh", "-c", 'cliphist decode "$1" | wl-copy', "sh", id]); }
    function remove(id) {
        Quickshell.execDetached(["sh", "-c", 'cliphist list | grep -P "^$1\t" | cliphist delete; rm -f "$2/$1.png"', "sh", id, thumbDir]);
        entries = entries.filter(e => e.id !== id);
    }
    function wipe() { Quickshell.execDetached(["sh", "-c", 'cliphist wipe; rm -f "$1"/*.png', "sh", thumbDir]); entries = []; }
}
