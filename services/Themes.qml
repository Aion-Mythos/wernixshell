// The theme catalogue and everything you can do with themes: apply, favourite, hide, duplicate, edit, import,
// export, delete, reset, and the light/dark mode (manual, follow the system, by time, or by sunset).
// Built-in themes live in data/themes (listed in index.json). Your own themes live in
// ~/.config/wernixshell/themes/<id>.json (listed in index.json there).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import "../utils/Hex.js" as Hex
import "../utils/Sun.js" as Sun

Singleton {
    id: root

    // ---------- the catalogue ----------
    // An entry: { id, label, custom, variants?, flavours: [{ id, label, mode, swatch: [5 hex colours], swatchTinted? }] }
    property var builtin: []
    property var custom: []
    property bool customBroken: false                     // your list of themes could not be read: do not write over it
    readonly property string customDir: Paths.config + "/themes"
    readonly property var all: builtin.concat(custom)
    readonly property int hiddenCount: all.filter(t => isHidden(t.id)).length
    // What the Theme Center shows: favourites first, hidden ones only when you ask for them.
    readonly property var catalogue: {
        const shown = all.filter(t => Settings.theme.showHidden || !isHidden(t.id));
        return shown.filter(t => isFavourite(t.id)).concat(shown.filter(t => !isFavourite(t.id)));
    }

    function find(id) { return all.find(t => t.id === id) ?? null; }
    // The seven Wernix palettes come in two dark looks (Deep and Tinted, see docs/design/colour-system.md); community and custom themes do not.
    function hasVariants(id) { return (find(id)?.variants ?? []).includes("tinted"); }
    function isFavourite(id) { return Settings.theme.favourites.includes(id); }
    function isHidden(id) { return Settings.theme.hidden.includes(id); }
    function toggleFavourite(id) { Settings.set("theme", "favourites", toggled(Settings.theme.favourites, id)); }
    function toggleHidden(id) { Settings.set("theme", "hidden", toggled(Settings.theme.hidden, id)); }
    function toggled(list, id) { return list.includes(id) ? list.filter(x => x !== id) : [...list, id]; }

    // ---------- applying ----------
    // Applying also sets the mode to the variant's own mode, so the light/dark switch always matches what you see.
    function apply(theme, flavour) {
        const f = find(theme)?.flavours.find(x => x.id === flavour);
        Settings.setMany("theme", f ? { name: theme, flavour: flavour, mode: f.mode } : { name: theme, flavour: flavour });
    }
    function applyDynamic(mode) { Settings.setMany("theme", { name: "dynamic", mode: mode }); }
    function reset() {                                    // back to Wernix dark, manual mode, no overrides
        Settings.setMany("theme", { name: "wernixos", flavour: "dark", mode: "dark", modeSource: "manual", accentOverride: "", locked: false, source: "", variant: "scheme-tonal-spot", contrast: 0 });
    }

    // ---------- light / dark mode ----------
    // Switch the mode. A static theme that has a variant for the new mode follows (Mocha -> Latte, Dark -> Light).
    function setMode(mode) {
        if (Settings.theme.mode !== mode) Qt.callLater(() => Settings.set("theme", "mode", mode));
    }
    Connections { target: Settings; function onReadyChanged() { root.evaluateAuto(); } }
    Connections {
        target: Settings.theme
        function onModeChanged() { Qt.callLater(root.followMode); }       // later, not inside the change itself (avoids a binding loop)
        function onModeSourceChanged() { root.evaluateAuto(); }
        function onDarkFromChanged() { root.evaluateAuto(); }
        function onDarkUntilChanged() { root.evaluateAuto(); }
        function onLatitudeChanged() { root.evaluateAuto(); }
        function onLongitudeChanged() { root.evaluateAuto(); }
    }
    function followMode() {
        if (Settings.theme.name === "dynamic") return;
        const t = find(Settings.theme.name);
        if (!t || t.flavours.some(f => f.id === Settings.theme.flavour && f.mode === Settings.theme.mode)) return;   // already right
        const match = t.flavours.find(f => f.mode === Settings.theme.mode);
        if (match) apply(t.id, match.id);
    }

    // Automatic modes: "system" follows the desktop's colour-scheme setting, "time" uses your dark hours, "sunset"
    // uses sunrise and sunset at your latitude and longitude.
    property string systemScheme: ""     // "" until it has been read
    property bool modeKnown: false       // the mode of this moment is set; not so during the first moments
    function evaluateAuto() {
        if (!Settings.ready || (Settings.theme.modeSource === "system" && systemScheme === "")) return;
        setAuto();
        if (!modeKnown) Qt.callLater(() => modeKnown = true);              // later, like setMode
    }
    function setAuto() {
        const source = Settings.theme.modeSource;
        if (source === "manual") return;
        const now = new Date();
        let night;
        if (source === "system") night = systemScheme === "dark";
        else if (source === "time") night = Sun.inWindow(now, Settings.theme.darkFrom, Settings.theme.darkUntil);
        else {
            if (Settings.theme.latitude === null || Settings.theme.longitude === null) return;   // no place set yet
            night = Sun.isNight(now, Settings.theme.latitude, Settings.theme.longitude);
        }
        setMode(night ? "dark" : "light");
    }
    SystemClock { precision: SystemClock.Minutes; onDateChanged: root.evaluateAuto() }

    // The desktop colour scheme (GNOME/GTK setting, which most apps and portals share). "default" counts as light.
    function parseScheme(text) { systemScheme = text.includes("prefer-dark") ? "dark" : "light"; evaluateAuto(); }
    Process {
        command: ["gsettings", "get", "org.gnome.desktop.interface", "color-scheme"]
        running: Settings.theme.modeSource === "system"
        onRunningChanged: if (!running) Qt.callLater(() => root.modeKnown = true)              // also when gsettings is not installed
        stdout: StdioCollector { onStreamFinished: root.parseScheme(text) }
    }
    // An answer that never comes must not hold back the wallpaper.
    Timer { interval: 2000; running: Settings.ready && !root.modeKnown; onTriggered: root.modeKnown = true }
    Process {                                             // stays running and prints a line when the setting changes
        command: ["gsettings", "monitor", "org.gnome.desktop.interface", "color-scheme"]
        running: Settings.theme.modeSource === "system"
        stdout: SplitParser { onRead: line => root.parseScheme(line) }
    }

    // ---------- your own themes ----------
    function customFile(slug) { return customDir + "/" + slug + ".json"; }
    // Waits until the file is written: what follows (applying or locking a theme) reads it straight away.
    function writeFile(path, text) { writer.path = path; writer.setText(text); }
    FileView { id: writer; preload: false; blockWrites: true }
    function swatchOf(colours, mode) {
        const base = mode === "light" ? Theme.wernixLight : Theme.wernixDark;
        return ["background", "surfaceContainerHigh", "primary", "secondary", "tertiary"].map(k => colours[k] ?? base[k] ?? "000000");
    }
    function saveIndex() { writeFile(customDir + "/index.json", JSON.stringify(custom, null, 1)); }
    FileView { id: peek; preload: false; blockLoading: true; printErrors: false }
    function onDisk(path) { peek.path = ""; peek.path = path; return peek.text() !== ""; }
    function uniqueSlug(label) {
        let slug = Hex.slug(label), n = 2;
        // index.json holds the list itself, and a file that is not in the list may still be somebody's.
        const taken = id => id === "index" || custom.some(t => t.id === "custom:" + id) || onDisk(customFile(id));
        while (taken(slug)) slug = Hex.slug(label) + "-" + n++;
        return slug;
    }

    // Make a new theme from a set of colours. Returns its id. `apply` it afterwards if you want it in use.
    function createCustom(label, mode, colours) {
        const slug = uniqueSlug(label);
        writeFile(customFile(slug), JSON.stringify({ name: "custom:" + slug, label: label, flavour: "custom", mode: mode, colours: colours }, null, 2));
        custom = [...custom, { id: "custom:" + slug, label: label, custom: true,
                               flavours: [{ id: "custom", label: mode === "light" ? "Light" : "Dark", mode: mode, swatch: swatchOf(colours, mode) }] }];
        saveIndex();
        return "custom:" + slug;
    }

    // One-at-a-time file reader: readThen(path, callback(text)).
    property var readCallback: null
    function readThen(path, callback) { readCallback = callback; reader.command = ["cat", path]; reader.running = true; }
    Process {
        id: reader
        stdout: StdioCollector { onStreamFinished: { const cb = root.readCallback; root.readCallback = null; if (cb) cb(text); } }
    }

    // Copy a theme (built-in or custom) into a new custom theme named "<label> copy", then apply it.
    function duplicate(id, flavour) {
        const t = find(id), f = t?.flavours.find(x => x.id === flavour);
        if (!t || !f) return;
        const path = t.custom ? customFile(id.slice(7)) : Quickshell.shellPath("data/themes/" + id + "/" + flavour + ".json");
        readThen(path, text => {
            try {
                const src = JSON.parse(text);
                const copy = createCustom(t.label + (f.label && !t.custom ? " " + f.label : "") + " copy", src.mode, src.colours);
                apply(copy, "custom");
            } catch (e) { console.warn("could not duplicate the theme:", e); }
        });
    }

    // Save the Dynamic palette that is on screen as a normal theme you can keep.
    function saveDynamicAsCustom(label) {
        if (!Object.keys(Theme.themeColours).length) return;
        apply(createCustom(label, Theme.themeMode, Theme.themeColours), "custom");
    }
    // Freeze the Dynamic palette (it stops following the wallpaper), or let it follow again.
    function lockDynamic(on) {
        if (on) {
            writeFile(Paths.state + "/dynamic-locked.json", JSON.stringify({ mode: Theme.themeMode, colours: Theme.dynamicColours }));
            Settings.set("theme", "locked", true);
        } else Settings.set("theme", "locked", false);
    }

    // Change one colour of a custom theme: `hex` is "rrggbb". The file is rewritten and the shell reloads it at once.
    function setColour(id, key, hex) {
        const t = find(id);
        if (!t?.custom) return;
        const colours = Object.assign({}, Theme.themeColours, { [key]: hex });
        const mode = t.flavours[0].mode;
        writeFile(customFile(id.slice(7)), JSON.stringify({ name: id, label: t.label, flavour: "custom", mode: mode, colours: colours }, null, 2));
        custom = custom.map(x => x.id === id ? Object.assign({}, x, { flavours: [Object.assign({}, x.flavours[0], { swatch: swatchOf(colours, mode) })] }) : x);
        saveIndex();
    }
    function rename(id, label) {
        const t = find(id);
        if (!t?.custom || label.trim() === "") return;
        custom = custom.map(x => x.id === id ? Object.assign({}, x, { label: label.trim() }) : x);
        saveIndex();
    }
    function deleteCustom(id) {
        if (!find(id)?.custom) return;
        if (Settings.theme.name === id) reset();
        if (id !== "custom:index") Quickshell.execDetached(["rm", "-f", customFile(id.slice(7))]);
        custom = custom.filter(x => x.id !== id);
        saveIndex();
    }

    // Import a theme file: JSON with a "colours" object (hex values with or without #) and an optional "mode".
    property string importMessage: ""
    function importFile(path) {
        importMessage = "";
        const p = path.trim().replace(/^~/, Paths.home);
        readThen(p, text => {
            try {
                const src = JSON.parse(text);
                const colours = {};
                for (const k in (src.colours ?? {})) { const h = Hex.normalize(src.colours[k]); if (h !== "") colours[k] = h; }
                if (!colours.background || !colours.primary || !colours.onSurface) throw new Error("it needs at least background, primary and onSurface colours");
                const mode = src.mode === "light" ? "light" : "dark";
                apply(createCustom(src.label ?? src.name ?? p.split("/").pop().replace(/\.json$/, ""), mode, colours), "custom");
                importMessage = "Imported.";
            } catch (e) { importMessage = "That file is not a usable theme: " + e.message; }
        });
    }
    // Export a theme to a file you can share (a copy of its JSON).
    function exportTheme(id, flavour, dest) {
        const t = find(id);
        if (!t) return;
        const src = t.custom ? customFile(id.slice(7)) : Quickshell.shellPath("data/themes/" + id + "/" + flavour + ".json");
        Quickshell.execDetached(["sh", "-c", 'mkdir -p "$(dirname "$2")" && cp "$1" "$2"', "sh", src, dest.replace(/^~/, Paths.home)]);
    }

    // For scripts: qs -c wernixshell ipc call themes apply catppuccin mocha-dark
    //              qs -c wernixshell ipc call themes applyDynamic light
    IpcHandler {
        target: "themes"
        function apply(theme: string, flavour: string): void { root.apply(theme, flavour); }
        function applyDynamic(mode: string): void { root.applyDynamic(mode); }
        function setMode(mode: string): void { root.setMode(mode); }
    }

    FileView {
        path: Quickshell.shellPath("data/themes/index.json")
        onLoaded: { try { root.builtin = JSON.parse(text()); } catch (e) { console.warn("data/themes/index.json is not valid JSON:", e); } }
    }
    FileView {
        path: root.customDir + "/index.json"
        printErrors: false
        onLoaded: { try { root.custom = JSON.parse(text()); } catch (e) { root.customBroken = true; console.warn("themes/index.json is not valid JSON"); } }
    }
    Component.onCompleted: { Quickshell.execDetached(["mkdir", "-p", customDir]); evaluateAuto(); }
}
