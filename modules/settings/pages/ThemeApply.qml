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
        ToggleRow { settingId: "theme.target.terminals"; text: "Terminals"; subtext: "kitty, Ghostty."
                    checked: Settings.theme.targets.terminals; onToggled: v => page.setTarget("terminals", v) }
        ToggleRow { settingId: "theme.target.gtk"; text: "GTK apps"; subtext: "GTK 3 and 4. Open GTK 3 apps change when reopened."
                    checked: Settings.theme.targets.gtk; onToggled: v => page.setTarget("gtk", v) }
        ToggleRow { settingId: "theme.target.qt"; text: "Qt apps"
                    checked: Settings.theme.targets.qt; onToggled: v => page.setTarget("qt", v) }
        ToggleRow { settingId: "theme.target.hyprland"; text: "Hyprland"; subtext: "Window borders."
                    checked: Settings.theme.targets.hyprland; onToggled: v => page.setTarget("hyprland", v) }
        ActionRow {
            destructive: true
            settingId: "theme.restore"
            label: "Restore original files"
            buttonText: "Restore"
            onActivated: { for (const k of ["terminals", "gtk", "qt", "hyprland"]) page.setTarget(k, false); SystemTheme.restore(); }
        }
    }


    function setTarget(key, on) { Settings.set("theme", "targets", Object.assign({}, Settings.theme.targets, { [key]: on })); }
}
