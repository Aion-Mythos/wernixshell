// The wallpapers that ship with Wernix Shell (assets/wallpapers/<theme>/<style>[-dark|-light].*, made by assets/wallpapers/generate.py).
// `all` is every picture found, sorted. `files` is the list pickers show: pictures with a "-dark" or "-light" ending only
// appear in the variant that matches the theme mode, so switching between dark and light swaps the list (and the bundled
// wallpaper in use, see below).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config

Singleton {
    id: root
    property var all: []
    readonly property string mode: Theme.themeMode === "light" ? "light" : "dark"
    readonly property var files: all.filter(f => !/-(dark|light)\.\w+$/.test(f) || f.indexOf("-" + mode + ".") >= 0)
    readonly property string dir: Quickshell.shellPath("assets/wallpapers")
    // "Wernix · Waves" from ".../wernix/waves-dark.jpg"
    function label(path) {
        const parts = path.split("/");
        const style = parts.pop().replace(/(-(dark|light))?\.\w+$/, ""), theme = parts.pop();
        return theme.charAt(0).toUpperCase() + theme.slice(1) + " · " + style.charAt(0).toUpperCase() + style.slice(1);
    }
    // The other variant of a bundled picture ("waves-dark.jpg" for "waves-light.jpg"), or the path itself when it has none.
    function variant(path, wanted) {
        const m = /-(dark|light)(\.\w+)$/.exec(path);
        if (!m || m[1] === wanted) return path;
        const twin = path.replace(/-(dark|light)(\.\w+)$/, "-" + wanted + "$2");
        return all.includes(twin) ? twin : path;
    }
    // The wallpaper folder of a native palette ("wernixos" keeps its pictures in "wernix"); "" for themes without pictures.
    function folderFor(themeName) {
        const f = themeName === "wernixos" ? "wernix" : themeName;
        return all.some(p => p.indexOf("/" + f + "/") >= 0) ? f : "";
    }
    // The same style in another palette's folder (".../wernix/glass-dark.jpg" -> ".../multani/glass-dark.jpg"), in the
    // current mode, or the path itself when that palette has no such picture.
    function inPalette(path, folder) {
        if (folder === "" || !all.includes(path)) return path;
        const parts = path.split("/");
        const file = parts.pop();
        parts.pop();
        const moved = variant(parts.join("/") + "/" + folder + "/" + file, mode);
        return all.includes(moved) ? moved : path;
    }
    // When you switch to another native palette and the wallpaper is one of the bundled pictures, move it to the same
    // style in the new palette. Your own pictures, and switches to community themes, leave the wallpaper alone. So does a
    // wallpaper each for light and dark: those two are yours to choose.
    readonly property string themeName: Settings.theme.name
    onThemeNameChanged: {
        if (Settings.wallpaper.separate) return;
        const cur = Wallpapers.current;
        const moved = inPalette(cur, folderFor(themeName));
        if (moved !== cur) Wallpapers.set(moved);
    }
    // When the theme mode changes and the wallpaper is a bundled dark/light picture, use its twin.
    onModeChanged: {
        if (Settings.wallpaper.separate) return;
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
