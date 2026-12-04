// Fonts: the main font, the clock font, the monospace font, the icon style, and whether the dashboard uses its
// decorative typefaces. Names must be fonts installed on the system (or bundled with the shell).
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Fonts"

    // Fonts offered in the menus: ones installed here, and the ones bundled with the shell.
    readonly property var choices: ["JetBrainsMono Nerd Font", "CaskaydiaCove Nerd Font", "Hack", "IBM Plex Sans", "Rubik", "Noto Sans", "Adwaita Sans",
                                    "Space Grotesk", "Outfit", "Bricolage Grotesque", "Syne", "IBM Plex Mono", "Space Mono", "Instrument Serif"]
    function options(current) {
        const list = page.choices.includes(current) ? page.choices : [current, ...page.choices];
        return list.map(f => ({ value: f, label: f }));
    }

    ConnectedRect {     // a preview in the fonts you picked
        width: parent.width; height: preview.implicitHeight + 36
        first: true; last: true
        Column {
            id: preview
            x: 20; y: 18; width: parent.width - 40; spacing: 10
            Label { text: "The quick brown fox, 0123456789"; font.pixelSize: 20 }
            Row { spacing: 24
                Label { text: Qt.formatTime(new Date(), Settings.timeFormat); font.family: Theme.fontClock; font.pixelSize: 34; color: Theme.accent }
                Label { anchors.verticalCenter: parent.verticalCenter; text: "CPU 12%   1.4 GiB/s   up 3h 10m"; font.family: Theme.fontMono; color: Theme.textDim; font.pixelSize: 14 }
                Row { anchors.verticalCenter: parent.verticalCenter; spacing: 10
                    Icon { text: "wifi"; size: 22 } Icon { text: "volume_up"; size: 22 } Icon { text: "battery_full"; size: 22 } Icon { text: "settings"; size: 22 } } }
        }
    }

    SectionHeader { text: "Fonts" }
    RowGroup {
        SelectRow {
            settingPath: "fonts.main"
            settingId: "font.main"
            label: "Main font"
            options: page.options(Settings.fonts.main)
            current: Settings.fonts.main
            onPicked: v => Settings.set("fonts", "main", v)
        }
        TextFieldRow {
            settingId: "font.another"
            settingPath: "fonts.main"
            label: "Another main font"; subtext: "Any installed font, then Enter."
            text: ""
            onAccepted: t => { if (t.trim() !== "") Settings.set("fonts", "main", t.trim()); }
        }
        SelectRow {
            settingPath: "fonts.clock"
            settingId: "font.clock"
            label: "Clock font"; subtext: "Bar and dashboard clock."
            options: page.options(Settings.fonts.clock)
            current: Settings.fonts.clock
            onPicked: v => Settings.set("fonts", "clock", v)
        }
        SelectRow {
            settingPath: "fonts.mono"
            settingId: "font.mono"
            label: "Monospace font"; subtext: "Numbers and data."
            options: page.options(Settings.fonts.mono)
            current: Settings.fonts.mono
            onPicked: v => Settings.set("fonts", "mono", v)
        }
        SelectRow {
            settingPath: "fonts.icons"
            settingId: "font.icons"
            label: "Icon style"
            options: [{ value: "Material Symbols Outlined", label: "Outlined" }, { value: "Material Symbols Rounded", label: "Rounded" }, { value: "Material Symbols Sharp", label: "Sharp" }]
            current: Settings.fonts.icons
            onPicked: v => Settings.set("fonts", "icons", v)
        }
    }
    SectionHeader { text: "Dashboard" }
    RowGroup {
        ToggleRow {
            settingPath: "fonts.extras"
            settingId: "font.extras"
            text: "Dashboard typefaces"; subtext: "Off = main font everywhere."
            checked: Settings.fonts.extras
            onToggled: v => Settings.set("fonts", "extras", v)
        }
    }
}
