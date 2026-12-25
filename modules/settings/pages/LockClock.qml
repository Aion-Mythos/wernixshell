// Lock Screen > Clock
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
    title: "Clock"

    SectionHeader { text: "Layout" }
    RowGroup {
        SelectRow {
            settingPath: "lock.layout"
            settingId: "lock.layout"
            label: "Layout"; subtext: "Card keeps the original look."
            options: [{ value: "centred", label: "Centred" }, { value: "card", label: "Glass card" }]
            current: Settings.lock.layout
            onPicked: v => page.set("layout", v)
        }
    }

    SectionHeader { text: "Clock" }
    RowGroup {
        SelectRow {
            settingPath: "lock.clockStyle"
            settingId: "lock.clockStyle"
            label: "Clock style"; subtext: "Hexagons, digital, analog, words, poster."
            options: LockStyles.CLOCK_STYLES
            current: Settings.lock.clockStyle
            onPicked: v => page.set("clockStyle", v)
        }
        SelectRow {
            settingPath: "lock.clockFont"
            settingId: "lock.clockFont"
            label: "Clock font"; subtext: "Automatic = the style's own."
            options: LockStyles.FONTS
            current: Settings.lock.clockFont
            onPicked: v => page.set("clockFont", v)
        }
        SliderRow {
            settingPath: "lock.clockScale"
            settingId: "lock.clockScale"
            icon: "format_size"; label: "Clock size"
            valueLabel: page.pct(Settings.lock.clockScale)
            to: 1.6; value: Settings.lock.clockScale
            onMoved: v => page.set("clockScale", Math.max(0.5, Math.round(v * 20) / 20))
        }
        SelectRow {
            settingPath: "lock.clockColor"
            settingId: "lock.clockColor"
            label: "Clock colour"; subtext: "From your theme."
            options: LockStyles.COLOUR_ROLES
            current: Settings.lock.clockColor
            onPicked: v => page.set("clockColor", v)
        }
        SelectRow {
            settingPath: "lock.clockPosition"
            settingId: "lock.clockPosition"
            label: "Clock position"
            options: LockStyles.POSITIONS
            current: Settings.lock.clockPosition
            onPicked: v => page.set("clockPosition", v)
        }
        ToggleRow {
            settingPath: "lock.showDate"
            settingId: "lock.showDate"
            text: "Show the date"
            checked: Settings.lock.showDate
            onToggled: v => page.set("showDate", v)
        }
        ToggleRow {
            settingPath: "lock.showSeconds"
            settingId: "lock.showSeconds"
            text: "Show seconds"; subtext: "Digital and analog clocks."
            checked: Settings.lock.showSeconds
            onToggled: v => page.set("showSeconds", v)
        }
    }
}
