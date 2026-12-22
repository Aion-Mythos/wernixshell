// The frame of every Lock Screen page: the live preview stays pinned at the top, and the helpers every lock option
// uses live here (set a value, apply or save a look). Pages put their groups inside it.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings.rows
import qs.services
import "../../utils/LockPresets.js" as Presets
import "../../utils/LockStyles.js" as LockStyles

PageBase {
    id: page
    stickyHeight: 180
    readonly property var preview: strip.preview

    readonly property var custom: Settings.lock.customPresets
    readonly property var currentValues: Presets.capture(Settings.lock)
    function set(key, value) { Settings.setMany("lock", { [key]: value, preset: "" }); }      // any change makes the look "custom"
    function apply(p) { Settings.setMany("lock", Object.assign({}, p.values, { preset: p.id })); }
    function saveCurrent(name) {
        const n = name.trim();
        if (n === "") return;
        const entry = { id: "custom-" + Presets.slug(n), name: n, values: page.currentValues };
        Settings.setMany("lock", { customPresets: page.custom.filter(p => p.id !== entry.id).concat([entry]), preset: entry.id });
        Toasts.show("bookmark", "Look saved", n);
    }
    function remove(id) { Settings.setMany("lock", { customPresets: page.custom.filter(p => p.id !== id), preset: "" }); }
    function pct(v) { return Math.round(v * 100) + "%"; }

    Process {
        id: paste
        command: ["wl-paste", "--no-newline"]
        stdout: StdioCollector {
            onStreamFinished: {
                const r = Presets.parse(text, Settings.lock);
                if (!r.ok) { Toasts.show("error", "Could not import", r.error, "warning"); return; }
                const entry = { id: "custom-" + Presets.slug(r.name), name: r.name, values: r.values };
                Settings.setMany("lock", Object.assign({}, r.values, { customPresets: page.custom.filter(p => p.id !== entry.id).concat([entry]), preset: entry.id }));
                Toasts.show("download_done", "Look imported", r.name);
            }
        }
    }

    sticky: LockStrip { id: strip; anchors.fill: parent }
}
