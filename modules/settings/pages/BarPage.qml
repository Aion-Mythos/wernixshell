// Bar: where the bar sits, how it looks and how big it is.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Bar"

    SectionHeader { text: "Position and look" }
    RowGroup {
        SelectRow {
            settingId: "bar.position"
            label: "Bar position"; subtext: "Along any edge of the screen. Left and right make a vertical bar."
            options: [{ value: "top", label: "Top" }, { value: "bottom", label: "Bottom" }, { value: "left", label: "Left (vertical)" }, { value: "right", label: "Right (vertical)" }]
            current: Settings.bar.position
            onPicked: v => Settings.set("bar", "position", v)
        }
        SelectRow {
            settingId: "bar.style"
            label: "Bar style"; subtext: "Islands: a capsule per group. Pill / Glass pill: one floating bar. Floating slab: a rounded block set in from the edges. Outline: a rim only. Straight: edge to edge. Neon: an accent rim. Edge tabs: islands attached to the screen edge. Centre notch: only the clock island. Dock: everything in one centred capsule. Fade: solid at the edge, fading inward. Line: one thin line. Transparent: nothing."
            options: [{ value: "islands", label: "Islands" }, { value: "pill", label: "Pill" }, { value: "glass", label: "Glass pill" }, { value: "floating", label: "Floating slab" }, { value: "outline", label: "Outline" }, { value: "neon", label: "Neon outline" }, { value: "tabs", label: "Edge tabs" }, { value: "notch", label: "Centre notch" }, { value: "straight", label: "Straight" }, { value: "fade", label: "Fade" }, { value: "line", label: "Line" }, { value: "dock", label: "Dock" }, { value: "transparent", label: "Transparent" }]
            current: Settings.bar.style
            onPicked: v => Settings.set("bar", "style", v)
        }
        SelectRow {
            settingId: "bar.size"
            label: "Bar size"; subtext: "Height of a horizontal bar, or width of a vertical one. Icons and text scale with it."
            options: [{ value: 30, label: "Small" }, { value: 36, label: "Normal" }, { value: 44, label: "Large" }, { value: 52, label: "Extra large" }]
            current: Settings.bar.height
            onPicked: v => Settings.set("bar", "height", v)
        }
    }
}
