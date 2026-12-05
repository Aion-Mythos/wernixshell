// Animations: turn shell motion on or off and set its speed.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Animations"

    RowGroup {
        ToggleRow {
            settingPath: "appearance.animations"
            settingId: "anim.on"
            text: "Animations"; subtext: "Off = no motion."
            checked: Settings.appearance.animations
            onToggled: v => Settings.set("appearance", "animations", v)
        }
        SelectRow {
            settingPath: "appearance.animationSpeed"
            settingId: "anim.speed"
            label: "Animation speed"
            options: [{ value: 0.5, label: "Slow" }, { value: 1, label: "Normal" }, { value: 1.5, label: "Fast" }, { value: 2, label: "Faster" }]
            current: Settings.appearance.animationSpeed
            onPicked: v => Settings.set("appearance", "animationSpeed", v)
        }
    }
}
