// The wallpapers that ship with Wernix Shell (assets/wallpapers/<theme>/<style>[-dark|-light].*, made by assets/wallpapers/generate.py).
// `all` is every picture found, sorted. `files` is the list pickers show: pictures with a "-dark" or "-light" ending only
// appear in the variant that matches the theme mode, so switching between dark and light swaps the list (and the bundled
// wallpaper in use, see below).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var all: []
    readonly property string mode: Theme.themeMode === "light" ? "light" : "dark"
    readonly property var files: all.filter(f => !/-(dark|light)\.\w+$/.test(f) || f.indexOf("-" + mode + ".") >= 0)
    readonly property string dir: Quickshell.shellPath("assets/wallpapers")
    // "Wernix · Bloom" from ".../wernix/bloom-dark.jpg"
    function label(path) {
        const parts = path.split("/");
        const style = parts.pop().replace(/(-(dark|light))?\.\w+$/, ""), theme = parts.pop();
        return theme.charAt(0).toUpperCase() + theme.slice(1) + " · " + style.charAt(0).toUpperCase() + style.slice(1);
    }
    // The other variant of a bundled picture ("bloom-dark.jpg" for "bloom-light.jpg"), or the path itself when it has none.
    function variant(path, wanted) {
        const m = /-(dark|light)(\.\w+)$/.exec(path);
        if (!m || m[1] === wanted) return path;
        const twin = path.replace(/-(dark|light)(\.\w+)$/, "-" + wanted + "$2");
        return all.includes(twin) ? twin : path;
    }
    // When the theme mode changes and the wallpaper is a bundled dark/light picture, use its twin.
    onModeChanged: {
        const cur = Wallpapers.current;
        if (cur !== "" && all.includes(cur)) {
            const twin = variant(cur, mode);
            if (twin !== cur) Wallpapers.set(twin);
        }
    }
    Process {
        running: true
        command: ["sh", "-c", "find \"$1\" -type f \\( -name '*.png' -o -name '*.jpg' -o -name '*.webp' \\) 2>/dev/null | sort", "sh", root.dir]
        stdout: StdioCollector { onStreamFinished: root.all = text.split("\n").filter(l => l !== "") }
    }
}
