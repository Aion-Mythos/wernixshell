// All user settings live in ONE file, ~/.config/wernixshell/shell.json. You can edit it by hand and the Settings
// window writes to it too. The whole file is kept in memory (`data`), so keys this shell doesn't know about (for
// example the old fork's) are written back untouched. Before the first write a copy is saved as shell.json.backup.
//
// Code reads  Settings.<group>.<key>  and changes a value with  Settings.set(group, key, value).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.services
import "../utils/BarStyles.js" as BarStyles
import "../utils/Layout.js" as Layout
import "../utils/Synth.js" as Synth

Singleton {
    id: root

    property var data: ({})                  // the parsed shell.json
    property bool broken: false              // true while the file can't be parsed (never overwrite it then)
    property bool backedUp: false
    property bool ready: false               // true once shell.json has been read (or found missing)
    property string pendingText: ""
    property real lastWrite: 0               // when we last saved; our own saves must not trigger a reload
    readonly property string path: Paths.config + "/shell.json"

    // A value the file doesn't have falls back to this.
    readonly property var defaults: ({
        theme: {
            name: "wernixos", flavour: "dark",                      // a theme folder + variant; "dynamic" = colours from the wallpaper; "custom:<id>" = yours
            themeVariant: "deep",                                   // dark look of the seven Wernix palettes: "deep" (near-black) | "tinted" (lifted, coloured); a small secret in Theme Center
            mode: "dark",                                           // the mode in use right now: "dark" | "light"
            modeSource: "manual",                                   // who picks the mode: "manual" | "system" | "time" | "sunset"
            darkFrom: "19:00", darkUntil: "07:00",                  // the dark hours for modeSource "time"
            latitude: null, longitude: null,                        // for modeSource "sunset" (degrees)
            variant: "scheme-tonal-spot", contrast: 0,              // Dynamic theme: palette style (exts --scheme), contrast -1..1
            accentOverride: "", locked: false, source: "",          // Dynamic: your own accent (hex), freeze the palette, a fixed source wallpaper
            favourites: [], hidden: [], showHidden: false,          // theme ids you starred / hid
            targets: { hyprland: false, gtk: false, qt: false, terminals: false }   // which other things follow the theme (applied in a later update)
        },
        launcher: { enableDangerousActions: false, view: "grid", hidden: [] },
        quick: {                                                    // Quick, the Alt+Space search bar (Settings > Quick)
            sources: ["calc", "planner", "projects", "windows", "files", "settings", "clipboard", "commands", "web", "emoji"],   // the sources that are ON (the order does not matter, results are ranked together); a source missing from the list is off. No apps: they belong to the launcher
            engine: "duckduckgo",                                   // web search: "duckduckgo" | "google" | "brave" | "startpage" | "bing" | "wikipedia" | "custom"
            customEngine: "https://duckduckgo.com/?q=%s",           // used when engine is "custom"; %s is replaced by what you typed
            terminal: "auto",                                       // terminal for ">" commands: "auto" (first one found) or a command such as "kitty", "foot" or "alacritty -e"
            timing: true                                            // a tiny "0.9 ms · 1,234 files" at the right of the search line while file results show
        },
        wallpaper: {
            dir: "~/Pictures/Wallpapers",
            visualiser: true,                                       // bars at the bottom of the desktop that move with the music
            fill: "fill",                                           // "fill" (crop) | "fit" | "stretch" | "centre" | "tile"
            transition: "hexagons",                                 // how the picture changes: "hexagons" | "circle" | "pixels" | "ascii" | "fade" | "random" (another one each time) | "none"
            separate: false,                                        // a wallpaper each for light and dark mode; which ones is in the state folder, see services/Wallpapers
            perScreen: false,                                       // a wallpaper for each screen; which ones is in the state folder, see services/ScreenWallpapers
            slideshow: false, slideshowMinutes: 30,   // change wallpaper on a timer
            onlyFavourites: false,                                  // the timers and Random choose from your favourites (kept in the state folder)
            videoPaused: false, videoMuted: true, videoSpeed: 1,    // live (video) wallpapers
            videoPauseFullscreen: true, videoPauseBattery: true,    // save power: pause while a window is fullscreen / on battery
            videoVolume: 0.5, videoFill: "fill", videoDim: 0,          // sound level, how the video fills the screen, darkening over it (0..0.7)
            videoPlaylist: false, videoPlaylistMinutes: 15,         // change to the next video on a timer
        },
        notifications: { timeout: 5 },                              // seconds
        timers: { focus: 25, rest: 5, quiet: true, sound: true },   // focus sessions: minutes of work and break, Do Not Disturb meanwhile; a sound when a timer ends, see services/Timers
        work: { folders: "code, Projects", usage: false },          // where your git projects are (names in your home, or full paths); count the time per app, see services/Work and Usage
        desktop: { clock: true, clockPosition: "topCentre", clockStyle: "poster", clockScale: 1.0, clockColor: "onSurface", clockFont: "auto", player: true, playerPosition: "bottomLeft", clockX: -1, clockY: -1, playerX: -1, playerY: -1 },   // a clock on the wallpaper (Settings > Wallpaper & style)
        lock: {                                                     // the lock screen (Settings > Lock Screen)
            enabled: false,                                         // off until you turn it on
            // clock
            clockStyle: "digital",                                  // see utils/LockStyles.js: digital | stacked | analogMinimal | analogClassic | analogNumbered | wordEn | wordUr | posterSolid | posterOutline | posterSerif
            clockFont: "auto", clockScale: 1.0, clockColor: "onSurface",   // "auto" = the style's own font; scale 0.5..1.6; a theme colour role
            clockPosition: "centre", showSeconds: false, showDate: true,   // topLeft | topCentre | topRight | centre | bottomLeft | bottomCentre | bottomRight
            layout: "centred",    // "centred" | "card": the original glass card look
            enterAnim: "blur",    // "blur" | "fade" | "none": how the screen comes in when you lock
            unlockAnim: "slide",    // "slide" | "dissolve" | "zoom" | "none": how it goes away when the password is right
            bgSource: "wallpaper",    // "wallpaper" (the desktop one) | "image" (bgImage) | "colour" (the theme colour)
            bgImage: "",    // path of your own picture for bgSource "image"
            bgBlur: 0.6,    // 0..1: how blurred the picture gets
            bgDim: 0.35,    // 0..0.8: how much it is darkened
            bgGrain: 0.05,    // 0..0.3: film grain (also hides banding)
            widgetMedia: true,    // the now-playing card
            widgetWeather: true,
            widgetBattery: true,
            widgetDate: false,
            widgetNotifs: true,
            notifPrivacy: "count",    // "hidden" | "count" | "previews": what the lock screen shows of your notifications (never the message text)
            passwordStyle: "pill",    // "pill" | "underline" | "dots"
            capsWarning: true,    // warn when Caps Lock seems to be on
            showProfile: true,    // your face, greeting and name above the password
            greeting: true,    // "Good evening," above the name
            displayName: "",    // name to show; empty = your user name
            message: "",    // a line of your own text under the name
            monitors: "primary",    // "primary" (full screen on the main monitor, clock only on the others) | "all"
            preset: "",    // id of the preset you applied last ("" = your own look)
            customPresets: [],    // your saved looks: [{ id, name, values }]
            mediaArtBackground: false,    // the cover of what is playing replaces the background picture
            quickToggles: false,    // Wi-Fi, Bluetooth, Do Not Disturb and volume buttons on the lock screen
            fingerprint: false,    // also unlock with a fingerprint (needs fprintd and packaging/install-fprint.sh; the password always works)
            screensaver: false,    // after a few minutes locked, the screen goes dark with a dim drifting clock
            screensaverMinutes: 5,    // minutes of no input before the screensaver
        },
        idle: { screenOff: 0, suspend: 0, lock: 0 },                         // minutes, 0 = never
        appearance: {
            animations: true, animationSpeed: 1,
            transparency: 0,                                        // 0..0.6: how see-through panels are
            rounding: 1,                                            // 0..1.5: multiplies the corner radius of panels and tiles
            borderWidth: 1                                          // 0..3 px: outline around panels
        },        // 1 = normal, 2 = twice as fast
        fonts: { main: "Adwaita Sans", clock: "Adwaita Sans", mono: "CaskaydiaCove Nerd Font", icons: "Material Symbols Rounded", extras: true },   // see Settings > Fonts
        region: { clock: "24", dataUnits: "binary" },                 // clock "24" | "12"; data sizes "binary" (KiB) | "decimal" (KB)
        nightLight: {                                               // warmer colours at night, see services/NightLight
            mode: "manual", on: false,                              // who turns it on: "manual" (then `on` counts) | "time" | "sunset" (the place is theme.latitude and longitude)
            from: "20:00", until: "07:00", temperature: 4500        // the hours for "time"; kelvin, lower is warmer
        },
        saver: { dim: true, refresh: true, keys: true },               // while saving power on battery, see services/PowerSaver
        display: { monitors: {} },                                     // your resolution and scale per monitor name, see services/Displays
        sounds: { on: true, volume: 0.6, theme: "soft", devices: true, windows: true, shell: true, alerts: true },      // the shell's own sounds and what they are for, see services/Sounds
        capture: { sound: false, textLanguages: [] },                  // record what the computer plays along with the screen, see services/Capture; tesseract languages for copying text, [] = the system's and English
        weather: { mode: "auto", city: "", latitude: null, longitude: null, units: "metric" },   // auto = found from your internet address
        dashboard: {                                                // Settings > Dashboard
            look: "hexagons", background: "honeycomb",              // a look of modules/dashboard/BigTime.qml; "glass" | "honeycomb" | "cover"
            side: "auto", lyrics: true,                             // beside the time: "auto" (music, else weather) | "weather" | "graphs" | "programs" | "apps" | "none"
            next: true, figures: true, waves: true, user: true      // what is next today, the four figures, hexagons that move with the music, user profile
        },
        shell: { layout: "ricer" },                                // "ricer" or "beginner", see utils/Layout.js
        // what only the Beginner Friendly layout remembers; pins are app ids, null = the same as the dock's
        beginner: { taskbarSize: 48, centred: true, pins: null },
        // the dock at the bottom; show is "hide", "empty" or "always"; size is the icon's; pins are app ids, null = not chosen yet
        dock: { on: true, show: "hide", delay: 350, size: 36, running: true, marks: true, pins: null,
                previews: true,                                    // pictures of an app's windows when you point at it, also on the taskbar
                badges: true },                                    // unread notifications on the app icons, also on the taskbar and in the launcher
        phone: { mark: true, lowBattery: false },                  // a paired phone (KDE Connect): the mark in the bar, a warning at 15%
        snap: { drag: true },                                      // drag a floating window to a screen edge to place it, see modules/snap
        bar: {
            height: 52, style: "rail",                            // bar height in pixels; the contents scale with it
            appIcons: true,                                         // the icons of the open apps on the workspaces, instead of dots
            topButton: true,                                        // the button at the top middle of the screen, for the dashboard
            corners: true,                                          // the right corners of the screen open the control panel; a button appears at the bottom one
            wallpaper: true,                                        // the wallpaper switcher, also on the taskbar of Beginner Friendly
            media: false, stats: false, title: false                // extras: what is playing, processor and memory, the window's title
        }
    })
    function get(group, key) {
        const v = data[group]?.[key];
        const d = defaults[group][key];
        // A value of the wrong kind (old files from the previous shell, hand edits) falls back to the default.
        return v !== undefined && v !== null && (d === null || d === undefined || typeof v === typeof d) ? v : d;
    }

    // The groups, as objects so the rest of the code reads like Settings.theme.name.
    readonly property QtObject theme: QtObject {
        readonly property string name: root.get("theme", "name")
        readonly property string flavour: root.get("theme", "flavour")   // file name, e.g. "mocha-dark"
        readonly property string themeVariant: root.get("theme", "themeVariant")   // "deep" | "tinted" (only dark Wernix palettes show it)
        readonly property string mode: root.get("theme", "mode")
        readonly property string modeSource: root.get("theme", "modeSource")
        readonly property string darkFrom: root.get("theme", "darkFrom")
        readonly property string darkUntil: root.get("theme", "darkUntil")
        readonly property var latitude: root.get("theme", "latitude")
        readonly property var longitude: root.get("theme", "longitude")
        readonly property string variant: root.get("theme", "variant")
        readonly property real contrast: root.get("theme", "contrast")
        readonly property string accentOverride: root.get("theme", "accentOverride")
        readonly property bool locked: root.get("theme", "locked")
        readonly property string source: root.get("theme", "source")
        readonly property var favourites: root.get("theme", "favourites")
        readonly property var hidden: root.get("theme", "hidden")
        readonly property bool showHidden: root.get("theme", "showHidden")
        readonly property var targets: root.get("theme", "targets")
    }
    readonly property QtObject launcher: QtObject {
        readonly property bool enableDangerousActions: root.get("launcher", "enableDangerousActions")
        readonly property string view: root.get("launcher", "view")            // "All apps" as "grid" | "list"
        // Favourites start from the old fork's key (favouriteApps) until you change them here.
        readonly property var favourites: root.data.launcher?.favourites ?? root.data.launcher?.favouriteApps ?? []
        readonly property var hidden: root.get("launcher", "hidden")           // app ids you hid from the launcher
    }
    readonly property QtObject quick: QtObject {
        readonly property var sources: root.get("quick", "sources")             // ids of the sources that are on (see utils/QuickSources.js)
        readonly property string engine: root.get("quick", "engine")
        readonly property string customEngine: root.get("quick", "customEngine")
        readonly property string terminal: root.get("quick", "terminal")
        readonly property bool timing: root.get("quick", "timing")
        function on(id) { return sources.includes(id); }
    }
    readonly property QtObject wallpaper: QtObject {
        readonly property string dir: root.get("wallpaper", "dir")
        readonly property string fill: root.get("wallpaper", "fill")
        readonly property string transition: root.get("wallpaper", "transition")
        readonly property bool separate: root.get("wallpaper", "separate")
        readonly property bool perScreen: root.get("wallpaper", "perScreen")
        readonly property bool slideshow: root.get("wallpaper", "slideshow")
        readonly property int slideshowMinutes: root.get("wallpaper", "slideshowMinutes")
        readonly property bool onlyFavourites: root.get("wallpaper", "onlyFavourites")
        readonly property bool videoPaused: root.get("wallpaper", "videoPaused")
        readonly property bool videoMuted: root.get("wallpaper", "videoMuted")
        readonly property real videoSpeed: root.get("wallpaper", "videoSpeed")
        readonly property bool videoPauseFullscreen: root.get("wallpaper", "videoPauseFullscreen")
        readonly property bool videoPauseBattery: root.get("wallpaper", "videoPauseBattery")
        readonly property bool visualiser: root.get("wallpaper", "visualiser")
        readonly property real videoVolume: root.get("wallpaper", "videoVolume")
        readonly property string videoFill: root.get("wallpaper", "videoFill")
        readonly property real videoDim: root.get("wallpaper", "videoDim")
        readonly property bool videoPlaylist: root.get("wallpaper", "videoPlaylist")
        readonly property int videoPlaylistMinutes: root.get("wallpaper", "videoPlaylistMinutes")
    }
    readonly property QtObject notifications: QtObject {
        readonly property int timeout: root.get("notifications", "timeout")
    }
    readonly property QtObject timers: QtObject {
        readonly property int focus: root.get("timers", "focus")
        readonly property int rest: root.get("timers", "rest")
        readonly property bool quiet: root.get("timers", "quiet")
        readonly property bool sound: root.get("timers", "sound")
    }
    readonly property QtObject work: QtObject {
        readonly property string folders: root.get("work", "folders")
        readonly property bool usage: root.get("work", "usage")
    }
    readonly property QtObject appearance: QtObject {
        readonly property bool animations: root.get("appearance", "animations")
        readonly property real animationSpeed: root.get("appearance", "animationSpeed")
        readonly property real transparency: root.get("appearance", "transparency")
        readonly property real rounding: root.get("appearance", "rounding")
        readonly property int borderWidth: root.get("appearance", "borderWidth")
    }
    readonly property QtObject sounds: QtObject {
        readonly property bool on: root.get("sounds", "on")
        readonly property real volume: root.get("sounds", "volume")
        readonly property string theme: Synth.themes[root.get("sounds", "theme")] ? root.get("sounds", "theme") : "soft"
        readonly property bool devices: root.get("sounds", "devices")
        readonly property bool windows: root.get("sounds", "windows")
        readonly property bool shell: root.get("sounds", "shell")
        readonly property bool alerts: root.get("sounds", "alerts")
    }
    readonly property QtObject dashboard: QtObject {
        readonly property string look: root.get("dashboard", "look")
        readonly property string background: root.get("dashboard", "background")
        readonly property string side: root.get("dashboard", "side")
        readonly property bool lyrics: root.get("dashboard", "lyrics")
        readonly property bool next: root.get("dashboard", "next")
        readonly property bool figures: root.get("dashboard", "figures")
        readonly property bool waves: root.get("dashboard", "waves")
        readonly property bool user: root.get("dashboard", "user")
    }
    readonly property QtObject bar: QtObject {
        readonly property int height: root.get("bar", "height")
        readonly property string style: BarStyles.current(root.get("bar", "style"))      // see utils/BarStyles.js
        readonly property bool wallpaper: root.get("bar", "wallpaper")
        readonly property bool media: root.get("bar", "media")
        readonly property bool stats: root.get("bar", "stats")
        readonly property bool title: root.get("bar", "title")
        readonly property bool appIcons: root.get("bar", "appIcons")
        readonly property bool corners: root.get("bar", "corners")
        readonly property bool topButton: root.get("bar", "topButton")
    }
    readonly property QtObject shell: QtObject {
        readonly property string layout: Layout.current(root.get("shell", "layout"))
    }
    readonly property QtObject beginner: QtObject {
        readonly property int taskbarSize: root.get("beginner", "taskbarSize")
        readonly property bool centred: root.get("beginner", "centred")
        readonly property var pins: root.get("beginner", "pins")
    }
    readonly property QtObject dock: QtObject {
        readonly property bool on: root.get("dock", "on")
        readonly property string show: root.get("dock", "show")
        readonly property int delay: root.get("dock", "delay")
        readonly property int size: root.get("dock", "size")
        readonly property bool running: root.get("dock", "running")
        readonly property bool marks: root.get("dock", "marks")
        readonly property bool previews: root.get("dock", "previews")
        readonly property bool badges: root.get("dock", "badges")
        readonly property var pins: root.get("dock", "pins")
    }
    readonly property QtObject phone: QtObject {
        readonly property bool mark: root.get("phone", "mark")
        readonly property bool lowBattery: root.get("phone", "lowBattery")
    }
    readonly property QtObject snap: QtObject {
        readonly property bool drag: root.get("snap", "drag")
    }
    readonly property QtObject fonts: QtObject {
        // The old short name "CaskaydiaCove NF" still works: it is the same family as the bundled "CaskaydiaCove Nerd Font".
        function family(name) { return name === "CaskaydiaCove NF" ? "CaskaydiaCove Nerd Font" : name; }
        readonly property string main: family(root.get("fonts", "main"))          // all normal text
        readonly property string clock: family(root.get("fonts", "clock"))        // the clock and big numbers
        readonly property string mono: family(root.get("fonts", "mono"))          // small data (times, speeds, names of hardware)
        readonly property string icons: root.get("fonts", "icons")        // the icon font
        readonly property bool extras: root.get("fonts", "extras")        // decorative typefaces on the desktop clock and lock screen
    }
    readonly property QtObject region: QtObject {
        readonly property string clock: root.get("region", "clock")
        readonly property string dataUnits: root.get("region", "dataUnits")
    }
    // The Qt time format for the chosen clock ("14:05" or "2:05 PM"); use it with Qt.formatTime / formatDateTime.
    readonly property string timeFormat: region.clock === "12" ? "h:mm AP" : "HH:mm"
    readonly property QtObject nightLight: QtObject {
        readonly property string mode: root.get("nightLight", "mode")          // "manual" | "time" | "sunset"
        readonly property bool on: root.get("nightLight", "on")
        readonly property string from: root.get("nightLight", "from")
        readonly property string until: root.get("nightLight", "until")
        readonly property real temperature: root.get("nightLight", "temperature")
    }
    readonly property QtObject capture: QtObject {
        readonly property bool sound: root.get("capture", "sound")
        readonly property var textLanguages: root.get("capture", "textLanguages")
    }
    readonly property QtObject weather: QtObject {
        readonly property string mode: root.get("weather", "mode")             // "auto" | "manual"
        readonly property string city: root.get("weather", "city")
        readonly property var latitude: root.get("weather", "latitude")
        readonly property var longitude: root.get("weather", "longitude")
        readonly property string units: root.get("weather", "units")           // "metric" | "imperial"
    }
    readonly property QtObject desktop: QtObject {
        readonly property bool clock: root.get("desktop", "clock")
        readonly property string clockPosition: root.get("desktop", "clockPosition")     // topLeft | topCentre | topRight | bottomLeft | bottomCentre | bottomRight | centre
        readonly property real clockScale: root.get("desktop", "clockScale")             // 0.5 .. 2
        readonly property string clockColor: root.get("desktop", "clockColor")           // a theme colour role
        // Where you dragged each widget, as a fraction of the free room (0..1). -1 = use the position preset.
        readonly property real clockX: root.get("desktop", "clockX")
        readonly property real clockY: root.get("desktop", "clockY")
        readonly property real playerX: root.get("desktop", "playerX")
        readonly property real playerY: root.get("desktop", "playerY")
        readonly property bool player: root.get("desktop", "player")                     // the mini music player
        readonly property string playerPosition: root.get("desktop", "playerPosition")   // same positions as the clock
        readonly property string clockFont: root.get("desktop", "clockFont")             // "auto" or a family name
        readonly property string clockStyle: root.get("desktop", "clockStyle")           // poster | greeting | big | stacked | minimal, or a lock clock style (utils/LockStyles.js)
    }
    readonly property QtObject lock: QtObject {
        readonly property bool enabled: root.get("lock", "enabled")
        readonly property string clockStyle: root.get("lock", "clockStyle")
        readonly property string clockFont: root.get("lock", "clockFont")
        readonly property real clockScale: root.get("lock", "clockScale")
        readonly property string clockColor: root.get("lock", "clockColor")
        readonly property string clockPosition: root.get("lock", "clockPosition")
        readonly property bool showSeconds: root.get("lock", "showSeconds")
        readonly property bool showDate: root.get("lock", "showDate")
        readonly property string layout: root.get("lock", "layout")   // "centred" | "card": the original glass card look
        readonly property string enterAnim: root.get("lock", "enterAnim")   // "blur" | "fade" | "none": how the screen comes in when you lock
        readonly property string unlockAnim: root.get("lock", "unlockAnim")   // "slide" | "dissolve" | "zoom" | "none": how it goes away when the password is right
        readonly property string bgSource: root.get("lock", "bgSource")   // "wallpaper" (the desktop one) | "image" (bgImage) | "colour" (the theme colour)
        readonly property string bgImage: root.get("lock", "bgImage")   // path of your own picture for bgSource "image"
        readonly property real bgBlur: root.get("lock", "bgBlur")   // 0..1: how blurred the picture gets
        readonly property real bgDim: root.get("lock", "bgDim")   // 0..0.8: how much it is darkened
        readonly property real bgGrain: root.get("lock", "bgGrain")   // 0..0.3: film grain (also hides banding)
        readonly property bool widgetMedia: root.get("lock", "widgetMedia")   // the now-playing card
        readonly property bool widgetWeather: root.get("lock", "widgetWeather")
        readonly property bool widgetBattery: root.get("lock", "widgetBattery")
        readonly property bool widgetDate: root.get("lock", "widgetDate")
        readonly property bool widgetNotifs: root.get("lock", "widgetNotifs")
        readonly property string notifPrivacy: root.get("lock", "notifPrivacy")   // "hidden" | "count" | "previews": what the lock screen shows of your notifications (never the message text)
        readonly property string passwordStyle: root.get("lock", "passwordStyle")   // "pill" | "underline" | "dots"
        readonly property bool capsWarning: root.get("lock", "capsWarning")   // warn when Caps Lock seems to be on
        readonly property bool showProfile: root.get("lock", "showProfile")   // your face, greeting and name above the password
        readonly property bool greeting: root.get("lock", "greeting")   // "Good evening," above the name
        readonly property string displayName: root.get("lock", "displayName")   // name to show; empty = your user name
        readonly property string message: root.get("lock", "message")   // a line of your own text under the name
        readonly property string monitors: root.get("lock", "monitors")   // "primary" (full screen on the main monitor, clock only on the others) | "all"
        readonly property string preset: root.get("lock", "preset")   // id of the preset you applied last ("" = your own look)
        readonly property var customPresets: root.get("lock", "customPresets")   // your saved looks: [{ id, name, values }]
        readonly property bool mediaArtBackground: root.get("lock", "mediaArtBackground")   // the cover of what is playing replaces the background picture
        readonly property bool quickToggles: root.get("lock", "quickToggles")   // Wi-Fi, Bluetooth, Do Not Disturb and volume buttons on the lock screen
        readonly property bool fingerprint: root.get("lock", "fingerprint")   // also unlock with a fingerprint (needs fprintd and packaging/install-fprint.sh; the password always works)
        readonly property bool screensaver: root.get("lock", "screensaver")   // after a few minutes locked, the screen goes dark with a dim drifting clock
        readonly property int screensaverMinutes: root.get("lock", "screensaverMinutes")   // minutes of no input before the screensaver
    }
    readonly property QtObject idle: QtObject {
        readonly property int screenOff: root.get("idle", "screenOff")
        readonly property int suspend: root.get("idle", "suspend")
        readonly property int lock: root.get("idle", "lock")             // minutes of no input before locking, 0 = never
    }

    // ---- reset and undo (used by the Settings window) ---------------------------------------------------------------
    // The last change is remembered with the values it replaced, so Settings can offer "Undo". Changes made in a quick
    // burst (dragging a slider) count as one. Things the shell changes by itself (dragging a widget, the automatic dark
    // mode, the tint sun in Theme Center, which has its own toast) are not remembered.
    property var lastChange: null                // { group, keys, before: { key: oldValue }, time }
    property bool undoing: false
    readonly property var untracked: ["desktop.clockX", "desktop.clockY", "desktop.playerX", "desktop.playerY", "display.monitors", "theme.mode", "theme.themeVariant", "dock.pins"]
    function defaultOf(group, key) { return defaults[group]?.[key]; }
    function isDefault(group, key) { return JSON.stringify(get(group, key)) === JSON.stringify(defaultOf(group, key)); }
    function reset(group, key) { setMany(group, { [key]: undefined }); }       // an undefined value is left out of the file: the default applies
    function undo() {
        const c = lastChange;
        if (!c) return;
        undoing = true;
        setMany(c.group, c.before);
        undoing = false;
        lastChange = null;
    }
    function remember(group, values) {
        const keys = Object.keys(values);
        if (undoing || keys.some(k => untracked.includes(group + "." + k))) return;
        const now = Date.now(), lc = lastChange;
        if (lc && lc.group === group && lc.keys.join() === keys.join() && now - lc.time < 1500) { lastChange = { group, keys, before: lc.before, time: now }; return; }
        const before = {};
        for (const k of keys) before[k] = data[group]?.[k];
        lastChange = { group, keys, before, time: now };
    }

    // Change one value, or several in one write so nothing sees a half-applied state.
    function set(group, key, value) { setMany(group, { [key]: value }); }
    function setMany(group, values) {
        if (broken || !ready) { console.warn("shell.json is not loaded or has a syntax error; change not saved"); return; }
        remember(group, values);
        store({ [group]: values });
    }
    // Several groups in one write: { group: { key: value } }. Used by setMany and by services/Backup, which checks `broken` first.
    function store(groups) {
        const next = JSON.parse(JSON.stringify(data));        // copy, so bindings see a new object
        for (const group in groups) next[group] = Object.assign(next[group] ?? {}, groups[group]);
        data = next;
        write();
    }

    signal written(bool ok)                      // how a write ended
    function write() {
        pendingText = JSON.stringify(data, null, 4) + "\n";
        lastWrite = Date.now();
        if (backedUp) file.setText(pendingText);
        else backup.running = true;                           // first write: keep a copy of the original first
    }
    // `cp -n` never overwrites an existing backup. Write the new file once the copy is done.
    Process {
        id: backup
        command: ["cp", "-n", root.path, root.path + ".backup"]
        onExited: { root.backedUp = true; file.setText(root.pendingText); }
    }

    FileView {
        id: file
        path: root.path
        printErrors: false             // the file may not exist yet
        watchChanges: true             // pick up hand edits
        onFileChanged: if (Date.now() - root.lastWrite > 1000) reload()
        onLoaded: {
            try { root.data = JSON.parse(text()); root.broken = false; }
            catch (e) { root.broken = true; console.warn("shell.json is not valid JSON:", e); }
            root.ready = true;
            root.migrateLegacy();
        }
        onSaved: root.written(true)
        onSaveFailed: { console.warn("shell.json could not be written; the change is lost at the next start"); root.written(false); }
        onLoadFailed: { root.ready = true; root.migrateLegacy(); }
    }

    // Older builds saved UI changes to settings.json. Merge it into shell.json once, then rename it.
    // The path is only set after shell.json is loaded, so merging can never write a half-empty file.
    property string legacyPath: ""
    function migrateLegacy() {
        if (legacyPath === "" && !broken) legacyPath = Paths.config + "/settings.json";
    }
    FileView {
        id: legacy
        path: root.legacyPath
        printErrors: false
        onLoaded: {
            let old = {};
            try { old = JSON.parse(text()); } catch (e) { return; }
            for (const group in old) {
                const values = {};
                for (const key in old[group]) if (old[group][key] !== null) values[key] = old[group][key];
                if (Object.keys(values).length) root.setMany(group, values);
            }
            Quickshell.execDetached(["mv", Paths.config + "/settings.json", Paths.config + "/settings.json.migrated"]);
        }
    }
}
