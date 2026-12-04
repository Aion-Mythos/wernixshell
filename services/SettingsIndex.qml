pragma Singleton
import QtQuick
import Quickshell
import "../utils/SettingsSearch.js" as SettingsSearch

Singleton {
    // The map of the Settings window: its pages, and every setting you can search for.
    // To add a setting to search: add a line to `entries` and give the matching tile (a row in modules/settings/rows) the same `settingId`.
    // `file` is the page file in modules/settings/pages/, `icon` a Material Symbols name.
    readonly property var pages: [
        // Appearance
        { file: "WallpaperStyle",     name: "Wallpaper & style", icon: "palette",       about: "Wallpaper, fill, animations", category: "appearance" },
        { file: "Fonts",              name: "Fonts",             icon: "font_download", about: "Main font, clock, icons", category: "appearance" },
        { file: "ThemeCenter",        name: "Theme Center",      icon: "format_paint",  about: "Colour themes, light and dark", category: "appearance" },
        { file: "LockStudio",         name: "Lock Screen",       icon: "lock",          about: "Clock, widgets, privacy", category: "appearance" },
        // Connectivity
        { file: "Network",            name: "Network",           icon: "wifi",          about: "Wi-Fi and connections", category: "connectivity" },
        { file: "Bluetooth",          name: "Bluetooth",         icon: "bluetooth",     about: "Pair and connect devices", category: "connectivity" },
        { file: "Audio",              name: "Audio",             icon: "volume_up",     about: "Volume, devices, app volumes", category: "connectivity" },
        { file: "Display",            name: "Display",           icon: "monitor",       about: "Brightness and monitors", category: "connectivity" },
        // Shell
        { file: "LauncherPage",       name: "Launcher",          icon: "apps",          about: "Views, favourites, hidden apps", category: "shell" },
        { file: "NotificationsPage",  name: "Notifications",     icon: "notifications", about: "Popups, timeouts, history", category: "shell" },
        { file: "Power",              name: "Power",             icon: "bolt",          about: "Screen off and sleep timers", category: "shell" },
        { file: "Region",             name: "Language & region", icon: "globe",         about: "Weather location, units, clock", category: "shell" },
        // About
        { file: "About",              name: "About",             icon: "info",          about: "Version, licence, credits", category: "about" }
    ]

    readonly property var raw: [
        { id: "theme.themes",   page: "ThemeCenter", title: "Themes", description: "Pick a colour theme for the shell", keywords: "colour color dark light palette wernix catppuccin nord gruvbox dracula" },
        { id: "theme.modeSource", page: "ThemeCenter", sub: "pages/ThemeMode.qml", title: "Light or dark mode", description: "Manual, follow the system, by time or at sunset", keywords: "night day schedule automatic sunrise" },
        { id: "theme.variant",  page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Palette style", description: "How the Dynamic theme turns the wallpaper into colours", keywords: "matugen tonal expressive monochrome" },
        { id: "theme.contrast", page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Contrast", description: "Make the Dynamic colours softer or stronger", keywords: "dynamic" },
        { id: "theme.accent",   page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Accent colour", description: "Your own accent for the Dynamic theme", keywords: "hex override colour color" },
        { id: "theme.locked",   page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Lock palette", description: "Keep Dynamic colours when the wallpaper changes", keywords: "freeze dynamic" },
        { id: "theme.import",   page: "ThemeCenter", title: "Import a theme", description: "Add a theme from a .json file", keywords: "custom file" },
        { id: "style.transparency", page: "ThemeCenter", sub: "pages/ThemeStyle.qml", title: "Panel transparency", description: "See-through panels", keywords: "opacity glass" },
        { id: "style.rounding", page: "ThemeCenter", sub: "pages/ThemeStyle.qml", title: "Corner rounding", description: "How round panels and buttons are", keywords: "radius sharp" },
        { id: "style.border",   page: "ThemeCenter", sub: "pages/ThemeStyle.qml", title: "Border width", description: "Outline around panels", keywords: "outline" },
        { id: "theme.target.terminals", page: "ThemeCenter", sub: "pages/ThemeApply.qml", title: "Theme terminals", description: "kitty and Ghostty follow the theme", keywords: "kitty ghostty terminal colours" },
        { id: "theme.target.gtk", page: "ThemeCenter", sub: "pages/ThemeApply.qml", title: "Theme GTK apps", description: "GTK 3 and 4 colours", keywords: "gtk adwaita apps" },
        { id: "theme.target.qt", page: "ThemeCenter", sub: "pages/ThemeApply.qml", title: "Theme Qt apps", description: "Qt colours through qtengine", keywords: "qt kde apps" },
        { id: "theme.target.hyprland", page: "ThemeCenter", sub: "pages/ThemeApply.qml", title: "Theme Hyprland", description: "Window border colours", keywords: "borders windows" },
        { id: "desk.clockPos",   page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Clock position", description: "Which corner or the middle the desktop clock sits in", keywords: "widget top bottom left right centre" },
        { id: "desk.clockStyle", page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Clock style", description: "Poster, greeting, big, stacked or minimal", keywords: "widget look" },
        { id: "desk.clockSize",  page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Clock size", description: "Scale the desktop clock", keywords: "bigger smaller widget" },
        { id: "desk.clockColor", page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Clock colour", description: "Colour of the desktop clock", keywords: "widget theme" },
        { id: "desk.clockFont",  page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Clock font", description: "Typeface of the desktop clock", keywords: "widget anurati montserrat orbitron" },
        { id: "desk.player",     page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Mini music player", description: "A small player on the desktop", keywords: "widget music spotify controls cover" },
        { id: "desk.playerPos",  page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Player position", description: "Which corner the mini player sits in", keywords: "widget music" },
        { id: "wall.visualiser", page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Music visualiser", description: "Bars on the desktop that move with the music", keywords: "cava audio spectrum" },
        { id: "desk.clock", page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Desktop clock", description: "A clock on the wallpaper", keywords: "widget time desktop" },
        { id: "pow.autolock", page: "Power", title: "Lock when idle", description: "Lock after no input", keywords: "auto lock screen idle" },
        { id: "bar.position", page: "WallpaperStyle", sub: "pages/BarPage.qml", title: "Bar position", description: "Top or bottom of the screen", keywords: "bar panel move" },
        { id: "bar.style", page: "WallpaperStyle", sub: "pages/BarPage.qml", title: "Bar style", description: "Islands, pill, straight or transparent", keywords: "bar panel topbar floating" },
        { id: "font.main", page: "Fonts", title: "Main font", description: "The font for all normal text", keywords: "typeface typography jetbrains" },
        { id: "font.clock", page: "Fonts", title: "Clock font", description: "The font for the clock and big numbers", keywords: "rubik time" },
        { id: "font.mono", page: "Fonts", title: "Monospace font", description: "For small data like speeds and times", keywords: "code caskaydia" },
        { id: "font.icons", page: "Fonts", title: "Icon style", description: "Rounded, outlined or sharp icons", keywords: "material symbols" },
        { id: "font.extras", page: "Fonts", title: "Dashboard typefaces", description: "Decorative fonts on the dashboard", keywords: "serif display variety" },
        { id: "theme.dynamic",  page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Dynamic theme", description: "Colours taken from your wallpaper", keywords: "matugen wallpaper generated" },
                        { id: "wall.dynMode",   page: "ThemeCenter", sub: "pages/ThemeMode.qml", title: "Dark theme", description: "Light or dark palette for the Dynamic theme", keywords: "light dark mode" },
        { id: "wall.random",     page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Random wallpaper", description: "Pick another image at random", keywords: "shuffle change" },
        { id: "wall.slideshow",  page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Slideshow", description: "Change the wallpaper automatically", keywords: "timer interval rotate" },
        { id: "wall.fill",       page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Fit mode", description: "Fill, fit, stretch, centre or tile an image", keywords: "wallpaper crop scale tile centre" },
        { id: "wall.folder",     page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Wallpaper folder", description: "Where wallpapers come from", keywords: "pictures directory path images choose" },
        { id: "live.play",       page: "WallpaperStyle", sub: "pages/LiveWallpapers.qml", title: "Play live wallpaper", description: "Play or pause the video wallpaper", keywords: "video animated pause" },
        { id: "live.sound",      page: "WallpaperStyle", sub: "pages/LiveWallpapers.qml", title: "Live wallpaper sound", description: "Play the video's audio", keywords: "mute audio" },
        { id: "live.speed",      page: "WallpaperStyle", sub: "pages/LiveWallpapers.qml", title: "Live wallpaper speed", description: "Playback speed", keywords: "video faster slower" },
        { id: "live.fullscreen", page: "WallpaperStyle", sub: "pages/LiveWallpapers.qml", title: "Pause when a window is fullscreen", description: "Saves power", keywords: "video live wallpaper game" },
        { id: "live.battery",    page: "WallpaperStyle", sub: "pages/LiveWallpapers.qml", title: "Pause on battery", description: "Video wallpapers drain the battery", keywords: "video live wallpaper laptop power" },
        { id: "live.cpu",        page: "WallpaperStyle", sub: "pages/LiveWallpapers.qml", title: "CPU and GPU use", description: "How much a video wallpaper costs", keywords: "performance usage" },
        { id: "wall.picker",    page: "WallpaperStyle", title: "Wallpaper picker", description: "Open the wallpaper grid", keywords: "choose change random" },
        { id: "bar.size",        page: "WallpaperStyle", sub: "pages/BarPage.qml", title: "Bar size", description: "Height of the top bar", keywords: "panel taskbar resize scale height small large" },
        { id: "anim.on",        page: "WallpaperStyle", sub: "pages/AnimationsPage.qml", title: "Animations", description: "Turn shell animations on or off", keywords: "motion transitions effects" },
        { id: "anim.speed",     page: "WallpaperStyle", sub: "pages/AnimationsPage.qml", title: "Animation speed", description: "How fast shell animations play", keywords: "motion faster slower" },
        { id: "net.wifi",       page: "Network", title: "Wi-Fi", description: "Turn wireless on or off", keywords: "wireless internet" },
        { id: "net.list",       page: "Network", title: "Available networks", description: "Connect to a Wi-Fi network", keywords: "connect password ssid" },
        { id: "bt.power",       page: "Bluetooth", title: "Bluetooth", description: "Turn Bluetooth on or off", keywords: "wireless" },
        { id: "bt.scan",        page: "Bluetooth", title: "Scan for new devices", description: "Look for devices in pairing mode", keywords: "pair discover" },
        { id: "bt.devices",     page: "Bluetooth", title: "Devices", description: "Paired and nearby devices", keywords: "headphones speaker keyboard mouse connect" },
        { id: "snd.output",     page: "Audio", title: "Output", description: "Speaker volume and device", keywords: "volume speakers headphones mute" },
        { id: "snd.input",      page: "Audio", title: "Input", description: "Microphone volume and device", keywords: "mic microphone mute" },
        { id: "snd.apps",       page: "Audio", title: "App volumes", description: "A volume slider for each app playing sound", keywords: "mixer" },
        { id: "disp.brightness", page: "Display", title: "Brightness", description: "Screen brightness", keywords: "backlight dim" },
        { id: "disp.monitors",  page: "Display", title: "Monitors", description: "Resolution, refresh rate and scale", keywords: "screen refresh" },
        { id: "reg.weather", page: "Region", title: "Weather location", description: "Find it automatically or type a city", keywords: "city place gps ip forecast" },
        { id: "reg.temp",    page: "Region", title: "Temperature unit", description: "Celsius or Fahrenheit", keywords: "weather degrees units" },
        { id: "reg.clock",   page: "Region", title: "Clock format", description: "12-hour or 24-hour time", keywords: "time am pm" },
        { id: "reg.data",    page: "Region", title: "Data sizes", description: "KiB/MiB or KB/MB", keywords: "units network speed binary decimal" },
        { id: "pow.screenoff",  page: "Power", title: "Turn the screen off", description: "After no keyboard or mouse input", keywords: "idle timeout dpms" },
        { id: "pow.suspend",    page: "Power", title: "Suspend", description: "Sleep after no input", keywords: "sleep idle timeout" },
        { id: "pow.lid",        page: "Power", title: "Closing the lid", description: "What happens when the lid closes", keywords: "laptop logind" },
        { id: "pow.lock",       page: "Power", title: "Lock screen", description: "Whether idle locks the screen", keywords: "security password" },
        { id: "lau.view",       page: "LauncherPage", title: "View", description: "Grid of big icons or a compact list", keywords: "grid list layout" },
        { id: "lau.rows",       page: "LauncherPage", title: "Rows visible", description: "How tall the list may grow before it scrolls", keywords: "height size" },
        { id: "lau.danger",     page: "LauncherPage", title: "Dangerous actions", description: "Show Log out, Reboot and Shut down under >", keywords: "power reboot shutdown logout" },
        { id: "lau.hidden",     page: "LauncherPage", title: "Hidden apps", description: "Apps you hid from the launcher", keywords: "unhide show" },
        { id: "lau.favs",       page: "LauncherPage", title: "Favourites", description: "Apps pinned at the top of the launcher", keywords: "pinned" },
        { id: "not.dnd",        page: "NotificationsPage", title: "Do Not Disturb", description: "Hide popups, keep them in the history", keywords: "dnd quiet silence" },
        { id: "not.time",       page: "NotificationsPage", title: "Popup time", description: "How long a popup stays on screen", keywords: "timeout duration" },
        { id: "not.history",    page: "NotificationsPage", title: "History", description: "Saved notifications", keywords: "clear delete" },
        { id: "lock.enabled", page: "LockStudio", title: "Lock screen", description: "Turn the lock screen on", keywords: "security password experimental" },
        { id: "lock.preset", page: "LockStudio", title: "Lock screen look", description: "Calm, Poster, Minimal, Info or your own", keywords: "preset theme" },
        { id: "lock.savePreset", page: "LockStudio", title: "Save lock look", description: "Keep this look as a preset", keywords: "preset store" },
        { id: "lock.exportPreset", page: "LockStudio", title: "Export lock look", description: "Copy it as JSON", keywords: "preset share backup" },
        { id: "lock.importPreset", page: "LockStudio", title: "Import lock look", description: "Paste JSON from the clipboard", keywords: "preset share restore" },
        { id: "about.about",    page: "About", title: "About Wernix Shell", description: "Licence, credits and config files", keywords: "version gpl credits" }
    ]
    // Each entry also knows its page's display name, so you can search "sound mute" and find it.
    readonly property var entries: raw.map(e => Object.assign({ pageName: pageOf(e.page).name }, e))

    function pageOf(file) { return pages.find(p => p.file === file) ?? pages[0]; }
    function pageIndex(file) { return Math.max(0, pages.findIndex(p => p.file === file)); }
    function search(query) { return SettingsSearch.search(entries, query); }
}
