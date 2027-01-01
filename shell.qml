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
import qs.modules.today
import qs.modules.toasts
import qs.modules.sounds
import qs.modules.lock
import qs.modules.onboarding
import qs.modules.clipboard
import qs.modules.session
import qs.modules.capture
import qs.modules.overview
import qs.modules.keybinds
import qs.modules.dock
import qs.modules.windows
import qs.modules.snap
import qs.modules.beginner
import qs.config
import qs.services

ShellRoot {
    id: root
    property bool taskbar: false           // Beginner Friendly is loaded. Only after the panels are closed: one opened while it loads could not be closed

    // Bundled fonts: services/BundledFonts.qml (started below) loads the ones your settings use at startup, and
    // each other one the first time a setting calls for it.

    Background {}
    Quick {}
    Picker {}
    Onboarding {}                          // the first-run wizard (also: Settings > About > Welcome tour)
    Idle {}
    Popouts {}
    Osd {}
    Dashboard {}
    Today {}
    Lock {}
    LoginTheme {}                          // writes the login screen colours for packaging/sync-sddm.sh
    Clipboard {}
    Session {}
    CaptureMenu {}
    Overview {}
    Switcher {}                            // Alt+Tab
    Snap {}
    SnapDrag {}
    Keybinds {}
    ToastStack {}
    ToastEvents {}
    SoundEvents {}
    Popups {}

    // Singletons load lazily; referencing them here starts them at boot: the bundled fonts, the notification server,
    // the theme list, the part that applies the theme to other programs (which must run to follow theme changes) and
    // the night light, and the capture, timer, planner, calendar, app time, backup and phone services (so their IPC calls work before anything shows them).
    // Super + Shift + T (or whatever you bind): the Settings window. hl.bind("SUPER + SHIFT + T", hl.dsp.global("wernixshell:settings"))
    GlobalShortcut { appid: "wernixshell"; name: "settings"; description: "Open the Settings window"; onPressed: SettingsState.toggle() }

    Component.onCompleted: {
        taskbar = Theme.beginner;
        [BundledFonts.families, Notifs.dnd, Themes.all, SystemTheme.targets, Weather.ready, Displays.monitors, NightLight.on, Capture.busy, Timers.ready, Planner.ready, Calendars.folder, Usage.ready, Sounds.ready, PowerSaver.active, Backup.busy, Vpn.any, Phone.ready];
    }

    // Only in Ricer's Dream. Variants creates one Bar per connected monitor and keeps them in sync on hotplug.
    LazyLoader {
        active: !Theme.beginner
        Scope {
            Variants {
                model: Quickshell.screens
                Bar {
                    required property var modelData // the ShellScreen for this instance
                    screen: modelData
                }
            }
            TopButton {}
            Corners {}
            CornerButton {}
            Dock {}
            Launcher {}
            Center {}
            NotifDrawer {}
            SettingsWindow {}
        }
    }
    // Only in Beginner Friendly. Loaded by path, so a mistake in there cannot stop the other layout from starting.
    LazyLoader { active: root.taskbar; source: "modules/beginner/Beginner.qml" }
    LauncherKeys {}

    // Changing the layout closes what is open. The Settings window stays.
    Connections {
        target: Theme
        function onBeginnerChanged() {
            for (const panel of [LauncherState, QuickState, ClipboardState, SessionState, KeybindsState, DashboardState, TodayState, OverviewState, SwitcherState, SnapState, Capture]) panel.open = false;
            Notifs.closePanels();
            PopoutState.close();
            BeginnerState.closeAll();
            Wallpapers.pickerOpen = false;
            root.taskbar = Theme.beginner;
        }
    }
}
