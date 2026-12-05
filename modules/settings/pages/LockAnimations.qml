// Lock Screen > Animations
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
    title: "Animations"

    SectionHeader { text: "Animations" }
    RowGroup {
        SelectRow {
            settingPath: "lock.enterAnim"
            settingId: "lock.enterAnim"
            label: "Locking"; subtext: "Off when animations are off."
            options: [{ value: "blur", label: "Blur and scale in" }, { value: "fade", label: "Fade in" }, { value: "none", label: "None" }]
            current: Settings.lock.enterAnim
            onPicked: v => { page.set("enterAnim", v); page.preview.replayLock(); }
        }
        SelectRow {
            settingPath: "lock.unlockAnim"
            settingId: "lock.unlockAnim"
            label: "Unlocking"
            options: [{ value: "slide", label: "Slide up" }, { value: "dissolve", label: "Dissolve" }, { value: "zoom", label: "Zoom" }, { value: "none", label: "None" }]
            current: Settings.lock.unlockAnim
            onPicked: v => { page.set("unlockAnim", v); page.preview.playUnlock(); }
        }
    }

    SectionHeader { text: "Screensaver" }
    RowGroup {
        ToggleRow {
            settingPath: "lock.screensaver"
            settingId: "lock.screensaver"
            text: "Screensaver"; subtext: "A dim, drifting clock."
            checked: Settings.lock.screensaver
            onToggled: v => page.set("screensaver", v)
        }
        SelectRow {
            settingPath: "lock.screensaverMinutes"
            visible: Settings.lock.screensaver
            settingId: "lock.screensaverMinutes"
            label: "Start after"
            options: [1, 2, 5, 10, 15, 30].map(n => ({ value: n, label: n + (n === 1 ? " minute" : " minutes") }))
            current: Settings.lock.screensaverMinutes
            onPicked: v => page.set("screensaverMinutes", v)
        }
    }
}
