// The wallpapers that ship with Wernix Shell (assets/wallpapers/<theme>/<style>.*, made by assets/wallpapers/generate.py).
// `files` is every picture found, sorted; pickers list them next to the ones in your own wallpaper folder.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var files: []
    readonly property string dir: Quickshell.shellPath("assets/wallpapers")
    // "Wernix · Aurora" from ".../wernixos/aurora.png"
    function label(path) {
        const parts = path.split("/");
        const style = parts.pop().replace(/\.\w+$/, ""), theme = parts.pop();
        return theme.charAt(0).toUpperCase() + theme.slice(1) + " · " + style.charAt(0).toUpperCase() + style.slice(1);
    }
    Process {
        running: true
        command: ["sh", "-c", "find \"$1\" -type f \\( -name '*.png' -o -name '*.jpg' -o -name '*.webp' \\) 2>/dev/null | sort", "sh", root.dir]
        stdout: StdioCollector { onStreamFinished: root.files = text.split("\n").filter(l => l !== "") }
    }
}
