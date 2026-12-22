// Fonts > Advanced: any installed font by name, the monospace font, the icon style and the decorative typefaces.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Advanced"
    // Fonts offered in the menus: ones installed here, and the ones bundled with the shell.
    readonly property var choices: ["Adwaita Sans", "Rubik", "IBM Plex Sans", "Noto Sans", "JetBrainsMono Nerd Font", "CaskaydiaCove Nerd Font", "Hack",
                                    "Space Grotesk", "Outfit", "Bricolage Grotesque", "Syne", "IBM Plex Mono", "Space Mono", "Instrument Serif"]
    function options(current) {
        const list = page.choices.includes(current) ? page.choices : [current, ...page.choices];
        return list.map(f => ({ value: f, label: f }));
    }

    SectionHeader { text: "Typefaces" }
    RowGroup {
        TextFieldRow {
            settingId: "font.another"
            settingPath: "fonts.main"
            label: "Another main font"; subtext: "Any installed font, then Enter."
            text: ""
            onAccepted: t => { if (t.trim() !== "") Settings.set("fonts", "main", t.trim()); }
        }
        SelectRow {
            settingPath: "fonts.mono"
            settingId: "font.mono"
            label: "Monospace font"; subtext: "Commands and code."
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
    SectionHeader { text: "Desktop and lock screen" }
    RowGroup {
        ToggleRow {
            settingPath: "fonts.extras"
            settingId: "font.extras"
            text: "Decorative typefaces"; subtext: "Off = main font everywhere."
            checked: Settings.fonts.extras
            onToggled: v => Settings.set("fonts", "extras", v)
        }
    }
}
