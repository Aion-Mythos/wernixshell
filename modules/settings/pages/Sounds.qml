// Sounds: whether the shell makes sounds, how loud, for what, and a button for each one to hear it.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Sounds"
    readonly property var groups: [{ name: "devices", path: "sounds.devices", title: "Devices", about: "Drives, USB devices, the charger, Bluetooth and monitors." },
        { name: "windows", path: "sounds.windows", title: "Windows", about: "Opening, closing, full screen and changing workspace." },
        { name: "shell", path: "sounds.shell", title: "The shell", about: "Panels, switches, volume, screenshots and the lock screen." },
        { name: "alerts", path: "sounds.alerts", title: "Alerts", about: "Notifications and warnings. Do Not Disturb keeps notifications silent." }]

    RowGroup {
        ToggleRow {
            settingPath: "sounds.on"; settingId: "sounds.on"
            text: "Sounds"; subtext: "Every one is calculated by the shell itself. Silent in game mode."
            checked: Settings.sounds.on
            onToggled: v => { Settings.set("sounds", "on", v); if (v) Sounds.play("on", true); }
        }
        SliderRow {
            settingPath: "sounds.volume"; settingId: "sounds.volume"
            label: "Loudness"; value: Settings.sounds.volume; valueLabel: Math.round(Settings.sounds.volume * 100) + "%"
            onMoved: v => Settings.set("sounds", "volume", Math.round(v * 100) / 100)
            onCommitted: Sounds.play("message", true)
        }
        SelectRow {
            settingPath: "sounds.theme"; settingId: "sounds.theme"
            label: "Sound theme"; subtext: "Soft is round, Glass rings, Retro is an old games console."
            options: Sounds.themes; current: Settings.sounds.theme
            onPicked: v => { Settings.set("sounds", "theme", v); Sounds.play("insert", true); }
        }
    }

    Repeater {
        model: page.groups
        Column {
            id: group
            required property var modelData
            width: parent?.width ?? 0
            spacing: 12
            RowGroup {
                width: parent.width
                ToggleRow {
                    settingPath: group.modelData.path; settingId: settingPath
                    text: group.modelData.title; subtext: group.modelData.about
                    checked: Settings.sounds[group.modelData.name]
                    onToggled: v => Settings.set("sounds", group.modelData.name, v)
                }
            }
            Flow {
                x: 16; width: parent.width - 32; spacing: 8
                opacity: Settings.sounds.on && Settings.sounds[group.modelData.name] ? 1 : 0.5
                Repeater {
                    model: Sounds.all.filter(s => s.group === group.modelData.name)
                    SettingsButton { required property var modelData; text: modelData.label; onClicked: Sounds.play(modelData.name, true) }
                }
            }
        }
    }
}
