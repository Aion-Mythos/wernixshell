//@ pragma UseQApplication
//@ pragma DefaultEnv QS_NO_RELOAD_POPUP=1
// Entry point. Quickshell loads this file; ShellRoot is the required top-level object.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.modules.bar
import qs.modules.launcher
import qs.modules.quick
import qs.modules.notifications
import qs.modules.wallpaper
import qs.modules.settings
import qs.modules.idle
import qs.modules.popouts
import qs.modules.osd
import qs.modules.dashboard
import qs.modules.toasts
import qs.modules.lock
import qs.modules.onboarding
import qs.modules.clipboard
import qs.modules.session
import qs.modules.keybinds
import qs.services

ShellRoot {
    // Bundled fonts: services/BundledFonts.qml (started below) loads the ones your settings use at startup, and
    // each other one the first time a setting calls for it.

    Background {}
    Launcher {}
    Quick {}
    Picker {}
    SettingsWindow {}
    Onboarding {}                          // the first-run wizard (also: Settings > About > Welcome tour)
    Idle {}
    Popouts {}
    Osd {}
    Dashboard {}
    Lock {}
    LoginTheme {}                          // writes the login screen colours for packaging/sync-sddm.sh
    Clipboard {}
    Session {}
    Keybinds {}
    ToastStack {}
    ToastEvents {}
    Popups {}
    Center {}

    // Singletons load lazily; referencing them here starts them at boot: the bundled fonts, the notification server,
    // the theme list and the part that applies the theme to other programs (which must run to follow theme changes).
    // Super + Shift + T (or whatever you bind): the Settings window. hl.bind("SUPER + SHIFT + T", hl.dsp.global("wernixshell:settings"))
    GlobalShortcut { appid: "wernixshell"; name: "settings"; description: "Open the Settings window"; onPressed: SettingsState.toggle() }

    Component.onCompleted: [BundledFonts.families, Notifs.dnd, Themes.all, SystemTheme.targets, Weather.ready, Displays.monitors]

    // Variants creates one Bar per connected monitor and keeps them in sync on hotplug.
    Variants {
        model: Quickshell.screens
        Bar {
            required property var modelData // the ShellScreen for this instance
            screen: modelData
        }
    }
}
