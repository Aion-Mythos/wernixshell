// The colours the UI uses. A theme is a JSON file in data/themes/ (or, for the Dynamic theme, the output of exts).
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

    property var themeColours: ({})      // colours of the selected theme (file or exts)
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

    // Named shortcuts, re-evaluated whenever `tokens` changes. The surfaces get their lightness from one ladder (utils/Colours.js).
    readonly property var depth: Colours.ladder(tokens, themeMode !== "light")
    function level(key) { return depth[key] ? "#" + depth[key] : "transparent"; }
    readonly property color background: level("background")
    // Tiles lie on a panel that is see-through itself, so they let through more than it does (solid stays solid).
    readonly property color surface: Qt.alpha(level("surface"), opacity * opacity)
    readonly property color surfaceHigh: Qt.alpha(level("surfaceHigh"), opacity * opacity)
    readonly property color text: c("onSurface")
    readonly property color textDim: c("onSurfaceVariant")
    readonly property color accent: c("primary")
    readonly property color primaryContainer: c("primaryContainer")
    readonly property color textOnPrimaryContainer: c("onPrimaryContainer")
    readonly property color tertiaryContainer: c("tertiaryContainer")
    readonly property color textOnTertiaryContainer: c("onTertiaryContainer")
    readonly property color accent2: c("secondary")           // second and third accent colours: used to tell things apart
    readonly property color accent3: c("tertiary")
    readonly property color surfaceTop: Qt.alpha(level("surfaceTop"), opacity * opacity)
    readonly property color textOnAccent: c("onPrimary")
    readonly property color outline: level("outline")
    readonly property color error: c("error")
    readonly property color secondaryContainer: c("secondaryContainer")      // selected sidebar item, badges
    readonly property color textOnSecondaryContainer: c("onSecondaryContainer")
    readonly property color surfaceLowest: c("surfaceContainerLowest")

    // Style settings (Settings > Theme Center > Style). `panel` is one step above the background, made see-through by
    // the transparency setting; use it for big floating surfaces. `radius(n)` scales a corner radius by the rounding setting.
    readonly property real opacity: 1 - (Settings.appearance.transparency || 0)    // 1 = solid; used for panels and tiles
    readonly property color panel: Qt.alpha(level("panel"), opacity)
    readonly property color edge: themeMode === "light" ? Qt.rgba(0, 0, 0, 0.14) : Qt.rgba(1, 1, 1, 0.11)    // lit rim of a floating panel
    readonly property int borderWidth: Settings.appearance.borderWidth
    // The shell is square with cut corners (components/CutShape), so small parts are only just rounded.
    function radius(n) { return Math.round(n * Settings.appearance.rounding / 4); }

    // The bar's own colours. It is painted in the accent colour (all styles but slate), so everything on it uses the ink that goes with that.
    readonly property bool beginner: Settings.shell.layout === "beginner"
    readonly property bool rail: !beginner && Settings.bar.style !== "slate"
    readonly property color barFill: rail ? Qt.alpha(accent, Math.max(0.6, opacity)) : panel          // the ink on it must stay readable
    readonly property color barText: rail ? textOnAccent : text
    readonly property color barDim: rail ? Qt.alpha(textOnAccent, 0.75) : textDim
    readonly property color barMark: rail ? textOnAccent : accent           // what is selected or on
    readonly property color barOnMark: rail ? accent : textOnAccent
    readonly property color barTile: rail ? Qt.alpha(textOnAccent, 0.16) : surfaceHigh
    readonly property color barError: !rail ? error : textOnAccent.hslLightness < 0.5 ? Qt.darker(error, 2.4) : Qt.lighter(error, 1.6)

    // Height of the top bar in pixels (a setting). Windows that sit under the bar use it to stay clear of it.
    readonly property int barHeight: beginner ? Settings.beginner.taskbarSize : Settings.bar.height
    readonly property string barPosition: beginner ? "bottom" : "left"      // the rail is always on the left, the taskbar at the bottom
    readonly property bool barVertical: barPosition === "left" || barPosition === "right"
    readonly property bool barAtBottom: !barVertical && barPosition !== "top"      // anything else (even an old value) means bottom
    readonly property int barTop: barPosition === "top" ? barHeight : 0          // space the bar takes on each edge
    readonly property int barBottom: barAtBottom ? barHeight : 0
    readonly property int barLeft: barPosition === "left" ? barHeight : 0
    readonly property int barRight: barPosition === "right" ? barHeight : 0

    // Animation lengths follow the animation settings: `dur(150)` is 150 ms at normal speed, shorter when you pick a
    // faster speed, and 0 (no animation) when animations are turned off.
    function dur(ms) { return Settings.appearance.animations ? Math.round(ms * 1.25 / Settings.appearance.animationSpeed) : 0; }
    readonly property int ease: Easing.InOutSine      // calm: every transition eases in and out the same way

    // One typeface for all text (Label.qml sets it); size, weight and colour show what matters. Text sizes come from one
    // short list, checked by tests/typography.test.mjs. The files are loaded by services/BundledFonts.qml.
    readonly property string font: Settings.fonts.main                 // chosen in Settings > Fonts
    readonly property string fontTitle: "Oxanium"                      // panel titles, the bar's clock and big figures: its corners are cut too
    readonly property string fontClock: Settings.fonts.clock
    readonly property string fontIcons: Settings.fonts.icons
    readonly property string fontMono: Settings.fonts.mono             // commands and code in Quick, times on the desktop player
    // Decorative typefaces of the desktop clock and the lock screen only. With the setting off they are the main font.
    readonly property bool extras: Settings.fonts.extras
    readonly property string fontDisplay: extras ? "Space Grotesk" : font
    readonly property string fontSerif: extras ? "Instrument Serif" : font
    readonly property string fontScript: extras ? "Fraunces" : font
    readonly property string fontHeading: extras ? "Bricolage Grotesque" : font
    readonly property string fontDramatic: extras ? "DM Serif Display" : font
    readonly property bool hasAnurati: Qt.fontFamilies().indexOf("Anurati") >= 0
    readonly property string fontPoster: hasAnurati ? "Anurati" : "Syncopate"   // the poster weekday: Anurati if you installed it (personal-use font, not bundled), else Syncopate Bold
    readonly property string fontSub: "Montserrat"                // the poster clock's date and time lines
    readonly property string fontDots: "Zen Dots"                // the desktop clock's three-letter weekday
    readonly property string fontTech: "Michroma"                // small tracked labels on the desktop clock
    readonly property string fontThin: "Jura"                    // fine digits on the desktop clock

    // Dynamic theme (theme.name = "dynamic"): the palette comes from the wallpaper, made by the external `exts` tool.
    // Static themes read their JSON file; custom themes ("custom:<id>") read ~/.config/wernixshell/themes/<id>.json.
    readonly property bool dynamic: Settings.theme.name === "dynamic"
    property string dynamicError: ""     // why the last exts run failed, shown in Theme Center
    property var dynamicColours: ({})    // the last palette exts made (before locking or saving it)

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

    // Run exts on the source wallpaper (a picture or a video) with the chosen palette style and contrast. A locked
    // palette skips this. The source is a fixed wallpaper if you picked one, else the current one.
    function regenerate() {
        if (!dynamic) return;
        if (Settings.theme.locked) { lockedFile.reload(); return; }
        const source = Settings.theme.source !== "" ? Settings.theme.source : Wallpapers.current;
        if (source !== "") runExts(source);
    }
    property var wanted: []              // the newest exts command; a run in progress is followed by this one
    function runExts(source) {
        wanted = ["exts", source, "--json", "-m", Settings.theme.mode,
                  "-s", Settings.theme.variant.replace("scheme-", ""), "--contrast", String(Settings.theme.contrast)];
        startExts();
    }
    function startExts() {
        if (exts.running) return;
        exts.exited = false;
        exts.command = wanted;
        exts.running = true;
    }
    readonly property bool outdated: exts.command.join("\n") !== wanted.join("\n")
    // Your own accent replaces the primary colour; the rest of the palette stays as exts made it.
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
        id: exts
        property bool exited: false      // a program that cannot start stops running without an exit
        stdout: StdioCollector { id: extsOut }
        stderr: StdioCollector { id: extsErr }
        onRunningChanged: if (!running && !exited) theme.dynamicError = "exts is not installed or could not start. Install it to use the Dynamic theme."
        onExited: code => {
            exited = true;
            if (theme.outdated) { Qt.callLater(theme.startExts); return; }
            if (code !== 0) { theme.dynamicError = extsErr.text.trim().split("\n").pop(); return; }
            try {
                const result = JSON.parse(extsOut.text);
                // exts puts the best-scoring colour first, often a near-black. Start from the most vivid one instead.
                const vivid = Colours.mostVivid(result.source_colors);
                if (vivid !== result.source_colors[0]) { Qt.callLater(theme.runExts, vivid); return; }
                theme.dynamicColours = Colours.fromExts(result.colors[result.mode]);
                theme.dynamicError = "";
                theme.showDynamic();
            } catch (e) { theme.dynamicError = "The output of exts could not be read."; }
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
            try {
                const t = JSON.parse(text());
                theme.themeColours = t.colours;
                theme.themeMode = t.mode;
            } catch (e) { console.warn("theme file is not readable:", theme.filePath, e); }
        }
    }

    // The two Wernix base files (see the top of this file).
    FileView {
        path: Quickshell.shellPath("data/themes/wernixos/" + (theme.tinted ? "dark-tinted" : "dark") + ".json")
        onLoaded: { try { theme.wernixDark = JSON.parse(text()).colours; } catch (e) { console.warn("wernixos theme is not readable:", e); } }
    }
    FileView {
        path: Quickshell.shellPath("data/themes/wernixos/light.json")
        onLoaded: { try { theme.wernixLight = JSON.parse(text()).colours; } catch (e) { console.warn("wernixos theme is not readable:", e); } }
    }
}
