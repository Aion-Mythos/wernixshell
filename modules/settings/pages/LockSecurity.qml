// Lock Screen > Password & Security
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
    title: "Password & Security"

    SectionHeader { text: "Privacy" }
    RowGroup {
        SelectRow {
            settingPath: "lock.notifPrivacy"
            settingId: "lock.notifPrivacy"
            label: "Notifications"; subtext: "What shows while locked."
            options: [{ value: "hidden", label: "Hidden" }, { value: "count", label: "Count only" }, { value: "previews", label: "App and title" }]
            current: Settings.lock.notifPrivacy
            onPicked: v => page.set("notifPrivacy", v)
        }
    }

    SectionHeader { text: "Password field" }
    RowGroup {
        SelectRow {
            settingPath: "lock.passwordStyle"
            settingId: "lock.passwordStyle"
            label: "Style"
            options: [{ value: "pill", label: "Pill" }, { value: "underline", label: "Underline" }, { value: "dots", label: "Dots only" }]
            current: Settings.lock.passwordStyle
            onPicked: v => page.set("passwordStyle", v)
        }
        ToggleRow {
            settingPath: "lock.capsWarning"
            settingId: "lock.capsWarning"
            text: "Caps Lock warning"
            checked: Settings.lock.capsWarning
            onToggled: v => page.set("capsWarning", v)
        }
    }

    SectionHeader { text: "Fingerprint" }
    RowGroup {
        ToggleRow {
            settingPath: "lock.fingerprint"
            settingId: "lock.fingerprint"
            text: "Fingerprint"; subtext: "Extra. The password still works."
            checked: Settings.lock.fingerprint
            onToggled: v => Settings.set("lock", "fingerprint", v)
        }
        InfoRow { label: "Needs"; subtext: "fprintd, an enrolled finger, install-fprint.sh." }
    }
}
