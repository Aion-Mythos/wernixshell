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
            settingId: "theme.modeSource"
            label: "Light or dark"; subtext: "Choose by hand, follow the system, use hours, or switch at sunset."
            options: [{ value: "manual", label: "Manual" }, { value: "system", label: "Follow system" },
                      { value: "time", label: "By time" }, { value: "sunset", label: "Sunrise and sunset" }]
            current: Settings.theme.modeSource
            onPicked: v => Settings.set("theme", "modeSource", v)
        }
        ToggleRow {
            visible: Settings.theme.modeSource === "manual"
            settingId: "wall.dynMode"
            text: "Dark theme"; subtext: "Off gives the light variant. Themes with a light variant switch with it."
            checked: Settings.theme.mode === "dark"
            onToggled: v => Themes.setMode(v ? "dark" : "light")
        }
        TextFieldRow {
            visible: Settings.theme.modeSource === "time"
            label: "Dark from"; subtext: "24-hour time, for example 19:00."
            text: Settings.theme.darkFrom
            onAccepted: t => { if (/^\d{1,2}:\d{2}$/.test(t)) Settings.set("theme", "darkFrom", t); }
        }
        TextFieldRow {
            visible: Settings.theme.modeSource === "time"
            label: "Dark until"; subtext: "24-hour time, for example 07:00."
            text: Settings.theme.darkUntil
            onAccepted: t => { if (/^\d{1,2}:\d{2}$/.test(t)) Settings.set("theme", "darkUntil", t); }
        }
        TextFieldRow {
            visible: Settings.theme.modeSource === "sunset"
            label: "Latitude"; subtext: "Degrees north (negative for south). Weather location will fill this in later."
            text: Settings.theme.latitude === null ? "" : String(Settings.theme.latitude)
            onAccepted: t => { const n = parseFloat(t); if (!isNaN(n) && Math.abs(n) <= 90) Settings.set("theme", "latitude", n); }
        }
        TextFieldRow {
            visible: Settings.theme.modeSource === "sunset"
            label: "Longitude"; subtext: "Degrees east (negative for west)."
            text: Settings.theme.longitude === null ? "" : String(Settings.theme.longitude)
            onAccepted: t => { const n = parseFloat(t); if (!isNaN(n) && Math.abs(n) <= 180) Settings.set("theme", "longitude", n); }
        }
    }
}
