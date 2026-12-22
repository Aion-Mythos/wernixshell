// Lock Screen > Monitors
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
    title: "Monitors"

    SectionHeader { text: "Monitors" }
    RowGroup {
        SelectRow {
            settingPath: "lock.monitors"
            settingId: "lock.monitors"
            label: "Full screen on"; subtext: "Others show the clock only."
            options: [{ value: "primary", label: "Main monitor" }, { value: "all", label: "All monitors" }]
            current: Settings.lock.monitors
            onPicked: v => page.set("monitors", v)
        }
    }
}
