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
    // Bundled IBM Plex Sans (SIL OFL, see assets/fonts/OFL.txt). Loading a file registers its
    // family with Qt, after which any Text can use font.family: "IBM Plex Sans".
    FontLoader { source: Quickshell.shellPath("assets/fonts/ibm-plex-sans-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/ibm-plex-sans-latin-400-italic.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/ibm-plex-sans-latin-500-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/ibm-plex-sans-latin-600-normal.woff2") }
    // Extra typefaces for the dashboard (all SIL OFL 1.1, see licenses/THIRD-PARTY.md).
    FontLoader { source: Quickshell.shellPath("assets/fonts/space-grotesk-latin-300-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/space-grotesk-latin-500-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/instrument-serif-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/instrument-serif-latin-400-italic.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/bricolage-grotesque-latin-600-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/fraunces-latin-400-italic.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/space-mono-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/ibm-plex-mono-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/unbounded-latin-500-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/syne-latin-600-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/outfit-latin-300-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/dm-serif-display-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/syncopate-latin-700-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/syncopate-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/zen-dots-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/michroma-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/jura-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/montserrat-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/montserrat-latin-500-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/orbitron-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/orbitron-latin-900-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/audiowide-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/krona-one-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/oxanium-latin-700-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/exo-2-latin-700-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/rajdhani-latin-600-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/lexend-zetta-latin-500-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/bruno-ace-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/aldrich-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/anta-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/gruppo-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/train-one-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/dotgothic16-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/dela-gothic-one-latin-400-normal.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/big-shoulders-display-latin-800-normal.woff2") }

    // The shell's default and menu fonts, bundled so no font package is needed (subsets: see assets/fonts/build-fonts.py).
    FontLoader { source: Quickshell.shellPath("assets/fonts/adwaita-sans-variable.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/caskaydia-cove-nerd-bold.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/caskaydia-cove-nerd-light.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/caskaydia-cove-nerd-regular.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/caskaydia-cove-nerd-semibold.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/hack-bold.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/hack-italic.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/hack-regular.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/jetbrains-mono-nerd-bold.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/jetbrains-mono-nerd-italic.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/jetbrains-mono-nerd-light.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/jetbrains-mono-nerd-medium.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/jetbrains-mono-nerd-regular.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/jetbrains-mono-nerd-semibold.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/material-symbols-outlined.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/material-symbols-rounded.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/material-symbols-sharp.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/noto-sans-bold.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/noto-sans-medium.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/noto-sans-regular.woff2") }
    FontLoader { source: Quickshell.shellPath("assets/fonts/rubik-variable.woff2") }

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

    // Singletons load lazily; referencing them here starts them at boot: the notification server, the theme list and
    // the part that applies the theme to other programs (which must run to follow theme changes).
    // Super + Shift + T (or whatever you bind): the Settings window. hl.bind("SUPER + SHIFT + T", hl.dsp.global("wernixshell:settings"))
    GlobalShortcut { appid: "wernixshell"; name: "settings"; description: "Open the Settings window"; onPressed: SettingsState.toggle() }

    Component.onCompleted: [Notifs.dnd, Themes.all, SystemTheme.targets, Weather.ready]

    // Variants creates one Bar per connected monitor and keeps them in sync on hotplug.
    Variants {
        model: Quickshell.screens
        Bar {
            required property var modelData // the ShellScreen for this instance
            screen: modelData
        }
    }
}
