// Toasts: short messages about the system itself ("Charger connected", "Game mode on"). Unlike notifications from
// apps they never go into the history; they show at the bottom of the screen for a few seconds.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var items: []              // newest last: { id, icon, title, body, kind: "info" | "long" | "warning" (red) }
    property int counter: 0

    function show(icon, title, body, kind) {
        const id = ++counter;
        if (kind === "warning") Sounds.play("warning");
        // Same title again: replace the old toast instead of stacking duplicates.
        items = [...items.filter(t => t.title !== title), { id: id, icon: icon, title: title, body: body ?? "", kind: kind ?? "info" }].slice(-3);
        const timer = expire.createObject(root, { toastId: id, interval: (kind ?? "info") === "info" ? 3000 : 6000 });
        timer.start();
    }
    Component {
        id: expire
        Timer {
            property int toastId
            onTriggered: { root.items = root.items.filter(t => t.id !== toastId); destroy(); }
        }
    }

    // qs -c wernixshell ipc call toasts add "Title" "More text"
    IpcHandler {
        target: "toasts"
        function add(title: string, body: string): void { root.show("info", title, body); }
    }
}
