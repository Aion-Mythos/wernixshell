// Apply to apps: which apps and tools follow the theme.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    id: page
    title: "Apply to apps"

    RowGroup {
        ToggleRow { settingId: "theme.target.terminals"; text: "Terminals"; subtext: "kitty and Ghostty colours. Open terminals reload on their own."
                    checked: Settings.theme.targets.terminals; onToggled: v => page.setTarget("terminals", v) }
        ToggleRow { settingId: "theme.target.gtk"; text: "GTK apps"; subtext: "Colours for GTK 3 and 4 apps, and their light or dark look."
                    checked: Settings.theme.targets.gtk; onToggled: v => page.setTarget("gtk", v) }
        ToggleRow { settingId: "theme.target.qt"; text: "Qt apps"; subtext: "Colours for Qt apps through qtengine."
                    checked: Settings.theme.targets.qt; onToggled: v => page.setTarget("qt", v) }
        ToggleRow { settingId: "theme.target.hyprland"; text: "Hyprland"; subtext: "Window border colours. Applies live; a Hyprland reload resets them until the shell applies them again."
                    checked: Settings.theme.targets.hyprland; onToggled: v => page.setTarget("hyprland", v) }
        ActionRow {
            label: "Restore original files"; subtext: "Puts back the config files as they were before the shell changed them, and reloads Hyprland."
            buttonText: "Restore"
            onActivated: { for (const k of ["terminals", "gtk", "qt", "hyprland"]) page.setTarget(k, false); SystemTheme.restore(); }
        }
    }


    function setTarget(key, on) { Settings.set("theme", "targets", Object.assign({}, Settings.theme.targets, { [key]: on })); }
}
}
