// Lock Screen: on or off and a ready-made look at the top, then one small sub-page per topic. The preview (the real
// lock surface, shrunk) stays pinned at the top of every one of them, and every option changes it at once.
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
    title: "Lock Screen"

    SectionHeader { text: "Lock screen" }
    RowGroup {
        ToggleRow {
            settingPath: "lock.enabled"
            settingId: "lock.enabled"
            text: "Lock screen (experimental)"; subtext: "Uses your login password."
            checked: Settings.lock.enabled
            onToggled: v => Settings.set("lock", "enabled", v)
        }
        ActionRow {
            settingId: "lock.lockNow"
            visible: Settings.lock.enabled
            label: "Lock now"; buttonText: "Hold to lock"; hold: true
            onActivated: Quickshell.execDetached(["qs", "-c", "wernixshell", "ipc", "call", "lock", "lock"])
        }
    }

    SectionHeader { text: "Look" }
    RowGroup {
        SelectRow {
            settingId: "lock.preset"
            label: "Look"; subtext: "Apply a ready-made look."
            options: Presets.BUILTIN.map(p => ({ value: p.id, label: p.name })).concat(page.custom.map(p => ({ value: p.id, label: p.name })))
                .concat(Settings.lock.preset === "" ? [{ value: "", label: "Custom" }] : [])
            current: Settings.lock.preset
            onPicked: v => { const p = Presets.find(v, page.custom); if (p) page.apply(p); }
        }
    }

    SectionHeader { text: "Customise" }
    RowGroup {
        NavRow { label: "Clock"; subtext: "Style, font, size, layout"; page: "pages/LockClock.qml" }
        NavRow { label: "Background"; subtext: "Picture, blur, dim, grain"; page: "pages/LockBackground.qml" }
        NavRow { label: "Widgets"; subtext: "Cards, quick toggles, profile"; page: "pages/LockWidgets.qml" }
        NavRow { label: "Password & Security"; subtext: "Privacy, password field, fingerprint"; page: "pages/LockSecurity.qml" }
        NavRow { label: "Animations"; subtext: "Locking, unlocking, screensaver"; page: "pages/LockAnimations.qml" }
        NavRow { label: "Monitors"; subtext: "Which screens show the full lock screen"; page: "pages/LockMonitors.qml" }
        NavRow { label: "Presets"; subtext: "Save, export and import looks"; page: "pages/LockPresets.qml" }
    }
}
