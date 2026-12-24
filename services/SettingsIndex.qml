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
        { file: "ThemeCenter",        name: "Theme Center",      icon: "format_paint",  about: "Colour themes, light and dark", category: "appearance" },
        { file: "Fonts",              name: "Fonts",             icon: "font_download", about: "Main font, clock, icons", category: "appearance" },
        // Desktop
        { file: "LauncherPage",       name: "Launcher",          icon: "apps",          about: "Views, favourites, hidden apps", category: "desktop" },
        { file: "QuickPage",          name: "Quick",             icon: "manage_search",          about: "Search popup, sources, file search", category: "desktop" },
        { file: "NotificationsPage",  name: "Notifications",     icon: "notifications", about: "Popups, timeouts, history", category: "desktop" },
        // System
        { file: "Network",            name: "Network",           icon: "wifi",          about: "Wi-Fi and connections", category: "system" },
        { file: "Bluetooth",          name: "Bluetooth",         icon: "bluetooth",     about: "Pair and connect devices", category: "system" },
        { file: "Audio",              name: "Audio",             icon: "volume_up",     about: "Volume, devices, app volumes", category: "system" },
        { file: "Display",            name: "Display",           icon: "monitor",       about: "Brightness and monitors", category: "system" },
        { file: "Power",              name: "Power",             icon: "bolt",          about: "Screen off and sleep timers", category: "system" },
        { file: "Region",             name: "Language & region", icon: "globe",         about: "Weather location, units, clock", category: "system" },
        // Security
        { file: "LockStudio",         name: "Lock Screen",       icon: "lock",          about: "Clock, widgets, privacy", category: "security" },
        // About
        { file: "About",              name: "About",             icon: "info",          about: "Version, licence, credits", category: "about" }
    ]

    // Names for the breadcrumbs ("Theme Center › Light or dark").
    readonly property var categories: ({ appearance: "Appearance", desktop: "Desktop", system: "System", security: "Security", about: "About" })
    readonly property var subNames: ({
        "pages/ThemeMode.qml": "Light or dark", "pages/ThemeDynamic.qml": "Dynamic theme", "pages/ThemeStyle.qml": "Style", "pages/ThemeApply.qml": "Apply to apps",
        "pages/DesktopPage.qml": "Desktop", "pages/BarPage.qml": "Bar", "pages/Wallpapers.qml": "Wallpapers",
        "pages/AnimationsPage.qml": "Animations",
        "pages/ThemeAdvanced.qml": "Advanced", "pages/FontsAdvanced.qml": "Advanced", "pages/DesktopAdvanced.qml": "Desktop › Advanced", "pages/LauncherAdvanced.qml": "Advanced",
        "pages/RegionAdvanced.qml": "Advanced", "pages/AboutAdvanced.qml": "Advanced",
        "pages/LockClock.qml": "Clock", "pages/LockBackground.qml": "Background", "pages/LockWidgets.qml": "Widgets", "pages/LockSecurity.qml": "Password & Security", "pages/LockAnimations.qml": "Animations", "pages/LockMonitors.qml": "Monitors", "pages/LockPresets.qml": "Presets"
    })
    function crumbs(entry) {
        const pg = pageOf(entry.page);
        return [pg.name, entry.sub ? subNames[entry.sub] ?? "" : ""].filter(x => x !== "");
    }

    readonly property var raw: [
        { id: "theme.themes",   page: "ThemeCenter", title: "Themes", description: "Pick a colour theme for the shell", keywords: "colour color dark light palette wernix catppuccin nord gruvbox dracula" },
        { id: "theme.modeSource", page: "ThemeCenter", sub: "pages/ThemeMode.qml", title: "Light or dark mode", description: "Manual, follow the system, by time or at sunset", keywords: "night day schedule automatic sunrise" },
        { id: "theme.variant",  page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Palette style", description: "How the Dynamic theme turns the wallpaper into colours", keywords: "exts tonal expressive monochrome" },
        { id: "theme.contrast", page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Contrast", description: "Make the Dynamic colours softer or stronger", keywords: "dynamic" },
        { id: "theme.accent",   page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Accent colour", description: "Your own accent for the Dynamic theme", keywords: "hex override colour color" },
        { id: "theme.locked",   page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Lock palette", description: "Keep Dynamic colours when the wallpaper changes", keywords: "freeze dynamic" },
        { id: "theme.import",   page: "ThemeCenter", sub: "pages/ThemeAdvanced.qml", title: "Import a theme", description: "Add a theme from a .json file", keywords: "custom file" },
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
        { id: "desk.clockColor", page: "WallpaperStyle", sub: "pages/DesktopAdvanced.qml", title: "Clock colour", description: "Colour of the desktop clock", keywords: "widget theme" },
        { id: "desk.clockFont",  page: "WallpaperStyle", sub: "pages/DesktopAdvanced.qml", title: "Clock font", description: "Typeface of the desktop clock", keywords: "widget anurati montserrat orbitron" },
        { id: "desk.player",     page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Mini music player", description: "A small player on the desktop", keywords: "widget music spotify controls cover" },
        { id: "desk.playerPos",  page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Player position", description: "Which corner the mini player sits in", keywords: "widget music" },
        { id: "wall.visualiser", page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Music visualiser", description: "Bars on the desktop that move with the music", keywords: "cava audio spectrum" },
        { id: "desk.clock", page: "WallpaperStyle", sub: "pages/DesktopPage.qml", title: "Desktop clock", description: "A clock on the wallpaper", keywords: "widget time desktop" },
        { id: "pow.autolock", page: "Power", title: "Lock when idle", description: "Lock after no input", keywords: "auto lock screen idle" },
        { id: "bar.position", page: "WallpaperStyle", sub: "pages/BarPage.qml", title: "Bar position", description: "Top or bottom of the screen", keywords: "bar panel move" },
        { id: "bar.style", page: "WallpaperStyle", sub: "pages/BarPage.qml", title: "Bar style", description: "Islands, pill, floating, straight, dock or notch", keywords: "bar panel topbar floating" },
        { id: "font.main", page: "Fonts", title: "Main font", description: "The font for all normal text", keywords: "typeface typography adwaita inter" },
        { id: "font.clock", page: "Fonts", title: "Clock font", description: "The font for the clock and big numbers", keywords: "rubik time" },
        { id: "font.mono", page: "Fonts", sub: "pages/FontsAdvanced.qml", title: "Monospace font", description: "For commands and code", keywords: "code caskaydia" },
        { id: "font.icons", page: "Fonts", sub: "pages/FontsAdvanced.qml", title: "Icon style", description: "Rounded, outlined or sharp icons", keywords: "material symbols" },
        { id: "font.extras", page: "Fonts", sub: "pages/FontsAdvanced.qml", title: "Decorative typefaces", description: "Display fonts on the desktop clock and lock screen", keywords: "serif display variety" },
        { id: "theme.dynamic",  page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Dynamic theme", description: "Colours taken from your wallpaper", keywords: "exts wallpaper generated" },
                        { id: "wall.dynMode",   page: "ThemeCenter", sub: "pages/ThemeMode.qml", title: "Dark theme", description: "Light or dark palette for the Dynamic theme", keywords: "light dark mode" },
        { id: "wall.slideshow",  page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Change automatically", description: "Change the wallpaper on a timer", keywords: "slideshow playlist video timer interval rotate" },
        { id: "wall.fill",       page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Fit", description: "Fill, fit, stretch, centre or tile", keywords: "wallpaper video crop scale tile centre" },
        { id: "wall.folder",     page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Wallpaper folder", description: "Where wallpapers come from", keywords: "pictures directory path images choose" },
        { id: "live.play",       page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Play live wallpaper", description: "Play or pause the video wallpaper", keywords: "video animated pause" },
        { id: "live.sound",      page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Live wallpaper sound", description: "Play the video's audio", keywords: "mute audio" },
        { id: "live.battery",    page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Pause on battery", description: "Video wallpapers drain the battery", keywords: "video live wallpaper laptop power" },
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
        { id: "disp.resolution", page: "Display", title: "Resolution", description: "Size and refresh rate of each monitor", keywords: "screen monitors hz mode" },
        { id: "disp.scale",     page: "Display", title: "Scale", description: "How large text and windows are", keywords: "screen monitors size zoom dpi bigger smaller" },
        { id: "reg.weather", page: "Region", title: "Weather location", description: "Find it automatically or type a city", keywords: "city place gps ip forecast" },
        { id: "reg.temp",    page: "Region", title: "Temperature unit", description: "Celsius or Fahrenheit", keywords: "weather degrees units" },
        { id: "reg.clock",   page: "Region", title: "Clock format", description: "12-hour or 24-hour time", keywords: "time am pm" },
        { id: "reg.data",    page: "Region", sub: "pages/RegionAdvanced.qml", title: "Data sizes", description: "KiB/MiB or KB/MB", keywords: "units network speed binary decimal" },
        { id: "pow.screenoff",  page: "Power", title: "Turn the screen off", description: "After no keyboard or mouse input", keywords: "idle timeout dpms" },
        { id: "pow.suspend",    page: "Power", title: "Suspend", description: "Sleep after no input", keywords: "sleep idle timeout" },
        { id: "pow.lid",        page: "Power", title: "Closing the lid", description: "What happens when the lid closes", keywords: "laptop logind" },
        { id: "pow.lock",       page: "Power", title: "Lock screen", description: "Whether idle locks the screen", keywords: "security password" },
        { id: "lau.view",       page: "LauncherPage", title: "View", description: "Grid of big icons or a compact list", keywords: "grid list layout" },
        { id: "lau.rows",       page: "LauncherPage", title: "Rows visible", description: "How tall the list may grow before it scrolls", keywords: "height size" },
        { id: "lau.danger",     page: "LauncherPage", sub: "pages/LauncherAdvanced.qml", title: "Dangerous actions", description: "Show Log out, Reboot and Shut down under >", keywords: "power reboot shutdown logout" },
        { id: "lau.hidden",     page: "LauncherPage", sub: "pages/LauncherAdvanced.qml", title: "Hidden apps", description: "Apps you hid from the launcher", keywords: "unhide show" },
        { id: "lau.favs",       page: "LauncherPage", sub: "pages/LauncherAdvanced.qml", title: "Favourites", description: "Apps pinned at the top of the launcher", keywords: "pinned" },
        { id: "quick.sources", page: "QuickPage", title: "Quick sources", description: "What the Alt + Space search looks through: files, settings, calculator, windows, clipboard, commands, web, emoji", keywords: "alt space search bar files windows clipboard emoji calculator commands switch on off" },
        { id: "quick.engine", page: "QuickPage", title: "Web search engine", description: "Where “Search the web for…” goes", keywords: "duckduckgo google brave bing startpage wikipedia browser quick" },
        { id: "quick.customEngine", page: "QuickPage", title: "Custom search address", description: "Your own web search address, %s is what you typed", keywords: "url engine quick" },
        { id: "quick.terminal", page: "QuickPage", title: "Terminal for commands", description: "The terminal for what you type after > in Quick, and for terminal apps", keywords: "kitty foot alacritty ghostty shell command quick" },
        { id: "quick.timing", page: "QuickPage", title: "Show file search time", description: "A tiny search time and file count at the right of the Quick search line", keywords: "speed milliseconds quick wernixd" },
        { id: "quick.status", page: "QuickPage", title: "wernixd status", description: "Whether the file-search daemon is running, and how many files it knows", keywords: "files index daemon search quick running" },
        { id: "quick.reindex", page: "QuickPage", title: "Reindex files", description: "Make wernixd read all your files again", keywords: "wernixd rebuild index files quick" },
        { id: "quick.keybind", page: "QuickPage", title: "Quick shortcut and prefixes", description: "Alt + Space opens Quick; > command, ? web, : emoji", keywords: "keybind hotkey shortcut alt space prefix krunner command web emoji" },
        { id: "not.dnd",        page: "NotificationsPage", title: "Do Not Disturb", description: "Hide popups, keep them in the history", keywords: "dnd quiet silence" },
        { id: "not.time",       page: "NotificationsPage", title: "Popup time", description: "How long a popup stays on screen", keywords: "timeout duration" },
        { id: "not.history",    page: "NotificationsPage", title: "History", description: "Saved notifications", keywords: "clear delete" },
        { id: "lock.enabled", page: "LockStudio", title: "Lock screen", description: "Turn the lock screen on", keywords: "security password experimental" },
        { id: "lock.preset", page: "LockStudio", title: "Lock screen look", description: "Calm, Poster, Minimal, Info or your own", keywords: "preset theme" },
        { id: "lock.savePreset", page: "LockStudio", sub: "pages/LockPresets.qml", title: "Save lock look", description: "Keep this look as a preset", keywords: "preset store" },
        { id: "lock.exportPreset", page: "LockStudio", sub: "pages/LockPresets.qml", title: "Export lock look", description: "Copy it as JSON", keywords: "preset share backup" },
        { id: "lock.importPreset", page: "LockStudio", sub: "pages/LockPresets.qml", title: "Import lock look", description: "Paste JSON from the clipboard", keywords: "preset share restore" },
        { id: "lock.layout", page: "LockStudio", sub: "pages/LockClock.qml", title: "Lock screen layout", description: "Centred or the glass card", keywords: "card centred original look" },
        { id: "lock.clockStyle", page: "LockStudio", sub: "pages/LockClock.qml", title: "Lock clock style", description: "Digital, analog, words or poster", keywords: "analog digital word urdu poster stacked outline serif face" },
        { id: "lock.clockFont", page: "LockStudio", sub: "pages/LockClock.qml", title: "Lock clock font", description: "Typeface of the lock clock", keywords: "typeface" },
        { id: "lock.clockScale", page: "LockStudio", sub: "pages/LockClock.qml", title: "Lock clock size", description: "Scale the lock clock", keywords: "bigger smaller" },
        { id: "lock.clockColor", page: "LockStudio", sub: "pages/LockClock.qml", title: "Lock clock colour", description: "Colour of the lock clock", keywords: "theme" },
        { id: "lock.clockPosition", page: "LockStudio", sub: "pages/LockClock.qml", title: "Lock clock position", description: "Where the clock sits", keywords: "top bottom centre left right" },
        { id: "lock.showDate", page: "LockStudio", sub: "pages/LockClock.qml", title: "Lock screen date", description: "Show the date under the clock", keywords: "" },
        { id: "lock.showSeconds", page: "LockStudio", sub: "pages/LockClock.qml", title: "Lock clock seconds", description: "Show seconds on the clock", keywords: "second hand" },
        { id: "lock.bgSource", page: "LockStudio", sub: "pages/LockBackground.qml", title: "Lock background", description: "Wallpaper, own picture or theme colour", keywords: "wallpaper image picture colour" },
        { id: "lock.bgImage", page: "LockStudio", sub: "pages/LockBackground.qml", title: "Lock picture", description: "Choose your own picture", keywords: "image wallpaper" },
        { id: "lock.bgBlur", page: "LockStudio", sub: "pages/LockBackground.qml", title: "Lock blur", description: "How blurred the background is", keywords: "blurry" },
        { id: "lock.bgDim", page: "LockStudio", sub: "pages/LockBackground.qml", title: "Lock dim", description: "How dark the background is", keywords: "darken brightness" },
        { id: "lock.bgGrain", page: "LockStudio", sub: "pages/LockBackground.qml", title: "Lock grain", description: "Film grain over the background", keywords: "noise banding" },
        { id: "lock.mediaArtBackground", page: "LockStudio", sub: "pages/LockBackground.qml", title: "Album art background", description: "Cover art behind the lock screen", keywords: "music spotify cover" },
        { id: "lock.widgetMedia", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock music card", description: "Cover and controls while locked", keywords: "widget player spotify" },
        { id: "lock.widgetWeather", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock weather card", description: "Weather while locked", keywords: "widget forecast" },
        { id: "lock.widgetBattery", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock battery card", description: "Battery while locked", keywords: "widget charge" },
        { id: "lock.widgetDate", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock date card", description: "Big day of the month while locked", keywords: "widget calendar" },
        { id: "lock.widgetNotifs", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock notifications card", description: "Notifications while locked", keywords: "widget" },
        { id: "lock.quickToggles", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock quick toggles", description: "Wi-Fi, Bluetooth, DND and volume while locked", keywords: "wifi bluetooth volume mute do not disturb" },
        { id: "lock.notifPrivacy", page: "LockStudio", sub: "pages/LockSecurity.qml", title: "Lock notification privacy", description: "Hidden, count only or app and title", keywords: "privacy previews hidden" },
        { id: "lock.passwordStyle", page: "LockStudio", sub: "pages/LockSecurity.qml", title: "Lock password style", description: "Pill, underline or dots", keywords: "field input" },
        { id: "lock.capsWarning", page: "LockStudio", sub: "pages/LockSecurity.qml", title: "Caps Lock warning", description: "Warn when Caps Lock seems on", keywords: "keyboard" },
        { id: "lock.showProfile", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock face and name", description: "Show your face and name", keywords: "profile avatar user" },
        { id: "lock.greeting", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock greeting", description: "Good evening above your name", keywords: "profile welcome" },
        { id: "lock.displayName", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock name", description: "The name shown on the lock screen", keywords: "profile user" },
        { id: "lock.message", page: "LockStudio", sub: "pages/LockWidgets.qml", title: "Lock message", description: "A line of your own text", keywords: "profile note quote" },
        { id: "lock.enterAnim", page: "LockStudio", sub: "pages/LockAnimations.qml", title: "Lock-in animation", description: "How the lock screen appears", keywords: "blur fade animation motion" },
        { id: "lock.unlockAnim", page: "LockStudio", sub: "pages/LockAnimations.qml", title: "Unlock animation", description: "How the lock screen goes away", keywords: "slide dissolve zoom animation motion" },
        { id: "lock.monitors", page: "LockStudio", sub: "pages/LockMonitors.qml", title: "Lock monitors", description: "Full screen on one monitor or all", keywords: "multi monitor display screens secondary" },
        { id: "lock.screensaver", page: "LockStudio", sub: "pages/LockAnimations.qml", title: "Lock screensaver", description: "A dim drifting clock after a while", keywords: "idle oled burn-in" },
        { id: "lock.screensaverMinutes", page: "LockStudio", sub: "pages/LockAnimations.qml", title: "Screensaver delay", description: "Minutes before the screensaver starts", keywords: "idle timeout" },
        { id: "lock.fingerprint", page: "LockStudio", sub: "pages/LockSecurity.qml", title: "Fingerprint unlock", description: "Also unlock with a fingerprint", keywords: "fprintd biometric finger" },
        { id: "about.copy", page: "About", title: "Copy system info", description: "For bug reports", keywords: "sysinfo clipboard" },
        { id: "about.config", page: "About", title: "Open the config folder", description: "~/.config/wernixshell", keywords: "files" },
        { id: "about.source", page: "About", title: "Source code", description: "Open the repository", keywords: "github git" },
        { id: "about.restart", page: "About", title: "Restart the shell", description: "Reload everything", keywords: "reload quickshell" },
        { id: "desk.resetPos", page: "WallpaperStyle", sub: "pages/DesktopAdvanced.qml", title: "Reset widget positions", description: "Reset clock and player", keywords: "drag placement" },
        { id: "snd.outputDevice", page: "Audio", title: "Output device", description: "Pick the speakers", keywords: "speakers headphones sink" },
        { id: "snd.inputDevice", page: "Audio", title: "Input device", description: "Pick the microphone", keywords: "mic source" },
        { id: "font.another", page: "Fonts", sub: "pages/FontsAdvanced.qml", title: "Another main font", description: "Type any installed font", keywords: "family typeface" },
        { id: "reg.city", page: "Region", title: "City", description: "Type a city for the weather", keywords: "weather place" },
        { id: "theme.restore", page: "ThemeCenter", sub: "pages/ThemeApply.qml", title: "Restore original files", description: "Undo theming of other apps", keywords: "gtk qt kitty backup" },
        { id: "theme.showHidden", page: "ThemeCenter", sub: "pages/ThemeAdvanced.qml", title: "Show hidden themes", description: "List themes you hid", keywords: "" },
        { id: "theme.reset", page: "ThemeCenter", sub: "pages/ThemeAdvanced.qml", title: "Reset theme", description: "Back to Wernix dark", keywords: "default" },
        { id: "theme.saveDynamic", page: "ThemeCenter", sub: "pages/ThemeDynamic.qml", title: "Save as a theme", description: "Keep the Dynamic colours", keywords: "custom" },
        { id: "theme.darkFrom", page: "ThemeCenter", sub: "pages/ThemeMode.qml", title: "Dark from", description: "Start of the dark hours", keywords: "schedule night" },
        { id: "theme.darkUntil", page: "ThemeCenter", sub: "pages/ThemeMode.qml", title: "Dark until", description: "End of the dark hours", keywords: "schedule morning" },
        { id: "theme.latitude", page: "ThemeCenter", sub: "pages/ThemeMode.qml", title: "Latitude", description: "For sunset mode", keywords: "sun location" },
        { id: "theme.longitude", page: "ThemeCenter", sub: "pages/ThemeMode.qml", title: "Longitude", description: "For sunset mode", keywords: "sun location" },
        { id: "wall.every", page: "WallpaperStyle", sub: "pages/Wallpapers.qml", title: "Slideshow interval", description: "Minutes between wallpapers", keywords: "slideshow timer" },
        { id: "lock.lockNow", page: "LockStudio", title: "Lock now", description: "Lock the screen right away", keywords: "lock screen" },
        { id: "about.tour", page: "About", title: "Welcome tour", description: "Run the first-run wizard again", keywords: "onboarding setup wizard intro" },
        { id: "about.about",    page: "About", sub: "pages/AboutAdvanced.qml", title: "About Wernix Shell", description: "Licence, credits and config files", keywords: "version gpl credits" }
    ]
    // Each entry also knows its page's display name, so you can search "sound mute" and find it.
    readonly property var entries: raw.map(e => Object.assign({ pageName: pageOf(e.page).name, crumb: crumbs(e).join(" › ") }, e))

    function pageOf(file) { return pages.find(p => p.file === file) ?? pages[0]; }
    function pageIndex(file) { return Math.max(0, pages.findIndex(p => p.file === file)); }
    function search(query) { return SettingsSearch.search(entries, query); }
}
