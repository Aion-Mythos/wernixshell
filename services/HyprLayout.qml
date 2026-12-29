// Current Hyprland tiling layout (general:layout) and switching between built-in layouts.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io

Singleton {
    id: root

    property string current: "dwindle"
    readonly property var layouts: [
        { id: "dwindle",   label: "Dwindle",   icon: "grid_view",  note: "Binary split tree" },
        { id: "master",    label: "Master",    icon: "view_list",  note: "Main pane and stack" },
        { id: "scrolling", label: "Scrolling", icon: "swap_horiz", note: "Horizontal strip" },
        { id: "monocle",   label: "Monocle",   icon: "fullscreen", note: "One window at a time" }
    ]

    function labelOf(id) {
        return layouts.find(l => l.id === id)?.label ?? id;
    }

    function set(layout) {
        if (!layout || layout === current) return;
        current = layout;
        Quickshell.execDetached(["hyprctl", "eval",
            "hl.config({ general = { layout = " + JSON.stringify(layout) + " } })"]);
        reread.restart();
    }

    function refresh() { reread.restart(); }

    Timer { id: reread; interval: 150; onTriggered: read.running = true }
    Process {
        id: read
        command: ["hyprctl", "getoption", "general:layout", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const obj = JSON.parse(text);
                    if (obj?.str) root.current = obj.str;
                } catch (e) {}
            }
        }
    }
    Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (event.name === "configreloaded") root.refresh();
        }
    }
    Component.onCompleted: read.running = true
}
