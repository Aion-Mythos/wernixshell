// Light & dark: choose how the light or dark mode is picked.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Light & dark"

    SectionHeader { text: "Mode" }
    RowGroup {
        SelectRow {
            settingPath: "theme.modeSource"
            settingId: "theme.modeSource"
            label: "Light or dark"; subtext: "Manual, system, hours or sunset."
            options: [{ value: "manual", label: "Manual" }, { value: "system", label: "Follow system" },
                      { value: "time", label: "By time" }, { value: "sunset", label: "Sunrise and sunset" }]
            current: Settings.theme.modeSource
            onPicked: v => Settings.set("theme", "modeSource", v)
        }
        ToggleRow {
            visible: Settings.theme.modeSource === "manual"
            settingId: "wall.dynMode"
            text: "Dark theme"; subtext: "Off = light."
            checked: Settings.theme.mode === "dark"
            onToggled: v => Themes.setMode(v ? "dark" : "light")
        }
        TextFieldRow {
            settingId: "theme.darkFrom"
            settingPath: "theme.darkFrom"
            visible: Settings.theme.modeSource === "time"
            label: "Dark from"; subtext: "e.g. 19:00"
            text: Settings.theme.darkFrom
            onAccepted: t => { if (/^\d{1,2}:\d{2}$/.test(t)) Settings.set("theme", "darkFrom", t); }
        }
        TextFieldRow {
            settingId: "theme.darkUntil"
            settingPath: "theme.darkUntil"
            visible: Settings.theme.modeSource === "time"
            label: "Dark until"; subtext: "e.g. 07:00"
            text: Settings.theme.darkUntil
            onAccepted: t => { if (/^\d{1,2}:\d{2}$/.test(t)) Settings.set("theme", "darkUntil", t); }
        }
        TextFieldRow {
            settingId: "theme.latitude"
            settingPath: "theme.latitude"
            visible: Settings.theme.modeSource === "sunset"
            label: "Latitude"; subtext: "Degrees north."
            text: Settings.theme.latitude === null ? "" : String(Settings.theme.latitude)
            onAccepted: t => { const n = parseFloat(t); if (!isNaN(n) && Math.abs(n) <= 90) Settings.set("theme", "latitude", n); }
        }
        TextFieldRow {
            settingId: "theme.longitude"
            settingPath: "theme.longitude"
            visible: Settings.theme.modeSource === "sunset"
            label: "Longitude"; subtext: "Degrees east."
            text: Settings.theme.longitude === null ? "" : String(Settings.theme.longitude)
            onAccepted: t => { const n = parseFloat(t); if (!isNaN(n) && Math.abs(n) <= 180) Settings.set("theme", "longitude", n); }
        }
    }
}
