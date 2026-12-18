// Lock Screen > Presets
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/LockPresets.js" as Presets
import "../../../utils/LockStyles.js" as LockStyles

LockBase {
    id: page
    title: "Presets"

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

    SectionHeader { text: "Presets" }
    RowGroup {
        TextFieldRow {
            settingId: "lock.savePreset"
            label: "Save this look"; subtext: "Type a name, press Enter."
            onAccepted: t => { page.saveCurrent(t); text = ""; }
        }
        ActionRow {
            destructive: true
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
