// Panel style: transparency, corner rounding and borders.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Panel style"
    property real dragTransparency: Settings.appearance.transparency

    RowGroup {
        SliderRow {
            settingId: "style.transparency"
            icon: "opacity"; label: "Panel transparency"
            valueLabel: Math.round(page.dragTransparency * 100) + "%"
            value: page.dragTransparency / 0.6; to: 1
            onMoved: v => page.dragTransparency = Math.round(v * 0.6 * 100) / 100
            onCommitted: Settings.set("appearance", "transparency", page.dragTransparency)
        }
        SelectRow {
            settingId: "style.rounding"
            label: "Corner rounding"; subtext: "How round panels, buttons and cards are."
            options: [{ value: 0, label: "Sharp" }, { value: 0.5, label: "Slight" }, { value: 1, label: "Normal" }, { value: 1.5, label: "Round" }]
            current: Settings.appearance.rounding
            onPicked: v => Settings.set("appearance", "rounding", v)
        }
        SelectRow {
            settingId: "style.border"
            label: "Border width"; subtext: "The thin outline around panels."
            options: [{ value: 0, label: "None" }, { value: 1, label: "Thin" }, { value: 2, label: "Thick" }]
            current: Settings.appearance.borderWidth
            onPicked: v => Settings.set("appearance", "borderWidth", v)
        }
    }
}
