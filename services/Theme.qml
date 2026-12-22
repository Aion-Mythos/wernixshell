// The colours the UI uses. A theme is a JSON file in data/themes/ (or, for the Dynamic theme, the output of matugen).
// The Wernix colour system (data/themes/wernixos) is always the base layer: any key a theme doesn't define
// (for example the success/warning/info status colours) comes from it, so no colour is hard-coded in QML.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/Colours.js" as Colours
import "../utils/Hex.js" as Hex

Singleton {
    id: theme

    property var themeColours: ({})      // colours of the selected theme (file or matugen)
    property string themeMode: "dark"    // "dark" | "light", decides which Wernix base layer is used
    property var wernixDark: ({})        // base layer, loaded from data/themes/wernixos/dark.json (dark-tinted.json while Tinted is on)
    property var wernixLight: ({})       // base layer, loaded from data/themes/wernixos/light.json

    // The Tinted dark variant: only for the seven Wernix palettes, only in their dark flavour; everything else is Deep.
    // The choice itself (Settings.theme.themeVariant) is remembered for dark mode even while the theme is light.
    readonly property bool tinted: Settings.theme.themeVariant === "tinted" && Settings.theme.flavour === "dark" && Themes.hasVariants(Settings.theme.name)

    // Base layer first, the theme's own values on top. Theme files store hex without '#'.
    readonly property var tokens: Object.assign({}, themeMode === "light" ? wernixLight : wernixDark, themeColours)
    // "transparent" is shown for a key nobody defines (and during the first moment before files are read).
    function c(key) { return tokens[key] ? "#" + tokens[key] : "transparent"; }

    // Named shortcuts, re-evaluated whenever `tokens` changes.
    readonly property color background: c("background")
    readonly property color surface: c("surfaceContainer")
    readonly property color surfaceHigh: c("surfaceContainerHigh")
    readonly property color text: c("onSurface")
    readonly property color textDim: c("onSurfaceVariant")
    readonly property color accent: c("primary")
    readonly property color primaryContainer: c("primaryContainer")
    readonly property color textOnPrimaryContainer: c("onPrimaryContainer")
    readonly property color tertiaryContainer: c("tertiaryContainer")
    readonly property color textOnTertiaryContainer: c("onTertiaryContainer")
    readonly property color accent2: c("secondary")           // second and third accent colours: used to tell things apart
    readonly property color accent3: c("tertiary")
    readonly property color surfaceTop: c("surfaceContainerHighest")
    readonly property color textOnAccent: c("onPrimary")
    readonly property color outline: c("outlineVariant")
    readonly property color error: c("error")
    readonly property color secondaryContainer: c("secondaryContainer")      // selected sidebar item, badges
    readonly property color textOnSecondaryContainer: c("onSecondaryContainer")
    readonly property color surfaceLowest: c("surfaceContainerLowest")

    // Style settings (Settings > Theme Center > Style). `panel` is the background colour made see-through by the
    // transparency setting; use it for big floating surfaces. `radius(n)` scales a corner radius by the rounding setting.
    readonly property real opacity: 1 - (Settings.appearance.transparency || 0)    // 1 = solid; used for panels and tiles
    readonly property color panel: Qt.alpha(background, 1 - (Settings.appearance.transparency || 0))
    readonly property int borderWidth: Settings.appearance.borderWidth
    function radius(n) { return Math.round(n * Settings.appearance.rounding); }

    // Height of the top bar in pixels (a setting). Windows that sit under the bar use it to stay clear of it.
    readonly property int barHeight: Settings.bar.height
    readonly property string barPosition: Settings.bar.position     // "top" | "bottom" | "left" | "right"
    readonly property bool barVertical: barPosition === "left" || barPosition === "right"
    readonly property bool barAtBottom: !barVertical && barPosition !== "top"      // anything else (even an old value) means bottom
    readonly property int barTop: barPosition === "top" ? barHeight : 0          // space the bar takes on each edge
    readonly property int barBottom: barAtBottom ? barHeight : 0
    readonly property int barLeft: barPosition === "left" ? barHeight : 0
    readonly property int barRight: barPosition === "right" ? barHeight : 0

    // Animation lengths follow the animation settings: `dur(150)` is 150 ms at normal speed, shorter when you pick a
    // faster speed, and 0 (no animation) when animations are turned off.
    function dur(ms) { return Settings.appearance.animations ? Math.round(ms / Settings.appearance.animationSpeed) : 0; }

    // Typeface from the Wernix colour system; the files are loaded by shell.qml.
    readonly property string font: Settings.fonts.main                 // chosen in Settings > Fonts
    readonly property string fontClock: Settings.fonts.clock
    readonly property string fontIcons: Settings.fonts.icons
    readonly property string fontMono: Settings.fonts.mono             // small data: times, speeds
    readonly property string fontData: Settings.fonts.mono             // longer data: processor name, percentages
    // The dashboard's decorative typefaces (bundled, loaded by shell.qml). With "Dashboard typefaces" off they all
    // become the main font, so the whole shell uses one family.
    readonly property bool extras: Settings.fonts.extras
    readonly property string fontDisplay: extras ? "Space Grotesk" : font        // big numbers: temperatures (Light 300, Medium 500)
    readonly property string fontSerif: extras ? "Instrument Serif" : font       // titles you read: songs, weather conditions
    readonly property string fontScript: extras ? "Fraunces" : font              // italic notes: the date, artists
    readonly property string fontHeading: extras ? "Bricolage Grotesque" : font  // short headings: tab names, week days (DemiBold 600)
    readonly property string fontWide: extras ? "Unbounded" : font               // one very big wide number: processor use (Medium 500)
    readonly property string fontCity: extras ? "Syne" : font                    // place names and ring labels (DemiBold 600)
    readonly property string fontLight: extras ? "Outfit" : font                 // light numbers: forecast temperatures (Light 300)
    readonly property bool hasAnurati: Qt.fontFamilies().indexOf("Anurati") >= 0
    readonly property string fontPoster: hasAnurati ? "Anurati" : "Syncopate"   // the poster weekday: Anurati if you installed it (personal-use font, not bundled), else Syncopate Bold
    readonly property string fontSub: "Montserrat"                // the poster clock's date and time lines
    readonly property string fontDots: "Zen Dots"                // the desktop clock's three-letter weekday
    readonly property string fontTech: "Michroma"                // small tracked labels on the desktop clock
    readonly property string fontThin: "Jura"                    // fine digits on the desktop clock
    readonly property string fontDramatic: extras ? "DM Serif Display" : font    // calendar month

    // Dynamic theme (theme.name = "dynamic"): the palette comes from the wallpaper, made by the external `matugen` tool.
    // Static themes read their JSON file; custom themes ("custom:<id>") read ~/.config/wernixshell/themes/<id>.json.
    readonly property bool dynamic: Settings.theme.name === "dynamic"
    property string dynamicError: ""     // why the last matugen run failed, shown in Theme Center
    property var dynamicColours: ({})    // the last palette matugen made (before locking or saving it)

    // Name and flavour change one after the other when settings load; wait until both are final
    // (callLater runs after the current changes) so we never try a half-matching file like catppuccin/dark.json.
    property string filePath: ""
    function updatePath() {
        const name = Settings.theme.name;
        filePath = dynamic ? ""
            : name.startsWith("custom:") ? Paths.config + "/themes/" + name.slice(7) + ".json"
            : Quickshell.shellPath("data/themes/" + name + "/" + (tinted ? "dark-tinted" : Settings.theme.flavour) + ".json");
    }
    Connections {
        target: Settings.theme
        function onNameChanged() { Qt.callLater(theme.updatePath); }
        function onFlavourChanged() { Qt.callLater(theme.updatePath); }
    }
    onTintedChanged: Qt.callLater(updatePath)        // Deep <-> Tinted (the setting itself, or a theme with or without variants)

    // Run matugen on the source wallpaper with the chosen scheme type and contrast. A locked palette skips this.
    function regenerate() {
        if (!dynamic) return;
        if (Settings.theme.locked) { lockedFile.reload(); return; }
        // The source is a fixed wallpaper if you picked one, else the current one. Videos can't be sampled by
        // matugen, so for a video the previous palette stays.
        const source = Settings.theme.source !== "" ? Settings.theme.source : Wallpapers.current;
        if (source === "" || Wallpapers.isVideo(source)) return;
        matugen.command = ["matugen", "image", source, "--prefer", "saturation", "-m", Settings.theme.mode,
                           "-t", Settings.theme.variant, "--contrast", String(Settings.theme.contrast), "-j", "hex", "--dry-run"];
        matugen.running = true;
    }
    // Your own accent replaces the primary colour; the rest of the palette stays as matugen made it.
    function withAccent(colours, mode) {
        const hex = Hex.normalize(Settings.theme.accentOverride);
        if (hex === "") return colours;
        const out = Object.assign({}, colours);
        const light = mode === "dark" ? out.onSurface : out.background;    // text colours taken from the palette itself
        const dark = mode === "dark" ? out.background : out.onSurface;
        out.primary = hex; out.surfaceTint = hex; out.onPrimary = Hex.wantsDarkText(hex) ? dark : light;
        return out;
    }
    function showDynamic() {
        themeColours = withAccent(dynamicColours, Settings.theme.mode);
        themeMode = Settings.theme.mode;
    }

    Connections { target: Wallpapers; function onCurrentChanged() { theme.regenerate(); } }
    Connections {
        target: Settings.theme
        function onModeChanged() { theme.regenerate(); }
        function onVariantChanged() { theme.regenerate(); }
        function onContrastChanged() { theme.regenerate(); }
        function onSourceChanged() { theme.regenerate(); }
        function onLockedChanged() { theme.regenerate(); }
        function onAccentOverrideChanged() { if (theme.dynamic && Object.keys(theme.dynamicColours).length) theme.showDynamic(); }
    }
    onDynamicChanged: regenerate()
    Component.onCompleted: { updatePath(); regenerate(); }

    Process {
        id: matugen
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    theme.dynamicColours = Colours.fromMatugen(JSON.parse(text).colors);
                    theme.dynamicError = "";
                    theme.showDynamic();
                } catch (e) { theme.dynamicError = "matugen's output could not be read."; }
            }
        }
        stderr: StdioCollector { id: matugenErr }
        onExited: code => {
            if (code !== 0) theme.dynamicError = code === -1 || matugenErr.text === ""
                ? "matugen is not installed or could not start. Install it to use the Dynamic theme."
                : "matugen failed: " + matugenErr.text.trim().split("\n").pop();
        }
    }

    // A locked Dynamic palette is kept in this file, so it survives restarts and wallpaper changes.
    FileView {
        id: lockedFile
        path: Paths.state + "/dynamic-locked.json"
        printErrors: false
        onLoaded: {
            if (!theme.dynamic || !Settings.theme.locked) return;
            try {
                const t = JSON.parse(text());
                theme.dynamicColours = t.colours;
                theme.themeColours = theme.withAccent(t.colours, t.mode);
                theme.themeMode = t.mode;
            } catch (e) { theme.dynamicError = "The locked palette could not be read."; }
        }
    }

    FileView {
        // Empty path = nothing to load (dynamic themes have no file).
        path: theme.filePath
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            const t = JSON.parse(text());
            theme.themeColours = t.colours;
            theme.themeMode = t.mode;
        }
    }

    // The two Wernix base files (see the top of this file).
    FileView {
        path: Quickshell.shellPath("data/themes/wernixos/" + (theme.tinted ? "dark-tinted" : "dark") + ".json")
        onLoaded: theme.wernixDark = JSON.parse(text()).colours
    }
    FileView {
        path: Quickshell.shellPath("data/themes/wernixos/light.json")
        onLoaded: theme.wernixLight = JSON.parse(text()).colours
    }
}
