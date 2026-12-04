// Lock Screen Studio: everything about how the lock screen looks and behaves, with presets you can save and share.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/LockPresets.js" as Presets

PageBase {
    id: page
    title: "Lock Screen"

    readonly property var custom: Settings.lock.customPresets
    readonly property var currentValues: Presets.capture(Settings.lock)
    function apply(p) { Settings.setMany("lock", Object.assign({}, p.values, { preset: p.id })); }
    function saveCurrent(name) {
        const n = name.trim();
        if (n === "") return;
        const id = Presets.slug(n);
        const entry = { id: "custom-" + id, name: n, values: page.currentValues };
        Settings.setMany("lock", { customPresets: page.custom.filter(p => p.id !== entry.id).concat([entry]), preset: entry.id });
        Toasts.show("bookmark", "Look saved", n);
    }
    function remove(id) { Settings.setMany("lock", { customPresets: page.custom.filter(p => p.id !== id), preset: "" }); }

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

    SectionHeader { text: "Lock screen" }
    RowGroup {
        ToggleRow {
            settingId: "lock.enabled"
            text: "Lock screen (experimental)"; subtext: "Uses your login password."
            checked: Settings.lock.enabled
            onToggled: v => Settings.set("lock", "enabled", v)
        }
        ActionRow {
            visible: Settings.lock.enabled
            label: "Lock now"; buttonText: "Lock"
            onActivated: Quickshell.execDetached(["qs", "-c", "wernixshell", "ipc", "call", "lock", "lock"])
        }
    }

    SectionHeader { text: "Presets" }
    RowGroup {
        SelectRow {
            settingId: "lock.preset"
            label: "Look"; subtext: "Apply a ready-made look."
            options: Presets.BUILTIN.map(p => ({ value: p.id, label: p.name })).concat(page.custom.map(p => ({ value: p.id, label: p.name })))
                .concat(Settings.lock.preset === "" ? [{ value: "", label: "Custom" }] : [])
            current: Settings.lock.preset
            onPicked: v => { const p = Presets.find(v, page.custom); if (p) page.apply(p); }
        }
        TextFieldRow {
            settingId: "lock.savePreset"
            label: "Save this look"; subtext: "Type a name, press Enter."
            onAccepted: t => { page.saveCurrent(t); text = ""; }
        }
        ActionRow {
            visible: page.custom.some(p => p.id === Settings.lock.preset)
            label: "Delete this look"; buttonText: "Delete"
            onActivated: page.remove(Settings.lock.preset)
        }
        ActionRow {
            settingId: "lock.exportPreset"
            label: "Export this look"; subtext: "Copies JSON to the clipboard."
            buttonText: "Copy"
            onActivated: { Quickshell.execDetached(["wl-copy", Presets.toJson(Presets.find(Settings.lock.preset, page.custom)?.name ?? "My look", page.currentValues)]); Toasts.show("content_copy", "Look copied", "Paste it to share."); }
        }
        ActionRow {
            settingId: "lock.importPreset"
            label: "Import a look"; subtext: "Reads JSON from the clipboard."
            buttonText: "Paste"
            onActivated: paste.running = true
        }
    }
}
