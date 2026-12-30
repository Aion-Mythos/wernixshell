// Makes other programs follow the shell theme: terminals (kitty, ghostty), GTK, Qt and Hyprland's window borders.
// Each one has a switch in Theme Center > "Apply the theme to". When a switch is on, the files are rewritten whenever
// the theme, its mode or the switches change.
//
// Safety: before the shell first changes a file you wrote, it keeps a copy next to it as "<file>.wernixshell.bak".
// Files the shell generates start with "wernixshell-managed". "Restore original files" puts everything back.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.config
import "../utils/Templates.js" as Templates

Singleton {
    id: root

    readonly property var targets: Settings.theme.targets
    readonly property string home: Paths.home

    // ---------- small helpers that run a shell snippet ----------
    function sh(script, args) { Quickshell.execDetached(["sh", "-c", script].concat(["sh"], args ?? [])); }

    // Write a file we generate. A file of yours with the same name is backed up first (once).
    // An unchanged file is left alone, see gtk().
    function put(path, text) {
        sh('f="$1"; mkdir -p "$(dirname "$f")"; ' +
           'if [ -e "$f" ] && ! grep -q wernixshell-managed "$f" && [ ! -e "$f.wernixshell.bak" ]; then cp "$f" "$f.wernixshell.bak"; fi; ' +
           'printf %s "$2" | cmp -s - "$f" || printf %s "$2" > "$f"', [path, text]);
    }
    // Make sure one of your config files contains `line` (added at the end if missing). Backs the file up first.
    function ensureLine(path, line) {
        sh('f="$1"; mkdir -p "$(dirname "$f")"; [ -e "$f" ] || touch "$f"; cp -n "$f" "$f.wernixshell.bak"; ' +
           'grep -qxF "$2" "$f" || printf "\\n%s\\n" "$2" >> "$f"', [path, line]);
    }

    // ---------- the targets ----------
    function terminals(c) {
        // Only for terminals that are installed or already have a config folder.
        const cfg = home + "/.config";
        sh('command -v kitty >/dev/null || [ -d "$1/kitty" ] || exit 0; ' +
           'mkdir -p "$1/kitty"; printf %s "$2" > "$1/kitty/wernixshell.conf"; ' +
           'f="$1/kitty/kitty.conf"; touch "$f"; cp -n "$f" "$f.wernixshell.bak"; ' +
           'grep -qxF "include wernixshell.conf" "$f" || printf "\\ninclude wernixshell.conf\\n" >> "$f"; ' +
           'pkill -USR1 -x kitty; true', [cfg, Templates.kitty(c)]);
        sh('command -v ghostty >/dev/null || [ -d "$1/ghostty" ] || exit 0; ' +
           'mkdir -p "$1/ghostty/themes"; printf %s "$2" > "$1/ghostty/themes/wernixshell"; ' +
           'f="$1/ghostty/config.ghostty"; touch "$f"; cp -n "$f" "$f.wernixshell.bak"; ' +
           'if grep -qE "^theme *=" "$f"; then sed -i -E "s|^theme *=.*|theme = wernixshell|" "$f"; else printf "\\ntheme = wernixshell\\n" >> "$f"; fi; ' +
           'pkill -USR2 -x ghostty; true', [cfg, Templates.ghostty(c)]);
    }
    function gtk(c, mode) {
        // gtk.css imports colors.css. In GTK 3 that file only points to wernixshell.css and never changes: KDE's colour-reload
        // module watches it, and Spotify crashes when it is written. So open GTK 3 apps get new colours when reopened.
        const css = Templates.gtk(c);
        // KDE's background service (any KDE app starts it) writes its own colours to the same files, which crashes Spotify
        // too, so switch off its GTK part. KDE 6 still reads kded5rc.
        sh('command -v kwriteconfig6 >/dev/null || exit 0; f="$1/kded5rc"; [ -e "$f" ] || touch "$f"; cp -n "$f" "$f.wernixshell.bak"; ' +
           'kwriteconfig6 --file "$f" --group Module-gtkconfig --key autoload --type bool false; ' +
           'busctl --user --auto-start=no call org.kde.kded6 /kded org.kde.kded6 unloadModule s gtkconfig >/dev/null 2>&1; true', [home + "/.config"]);
        for (const v of ["gtk-3.0", "gtk-4.0"]) {
            const gtk3 = v === "gtk-3.0";
            if (gtk3) put(home + "/.config/gtk-3.0/wernixshell.css", css);
            put(home + "/.config/" + v + "/colors.css", gtk3 ? "/* wernixshell-managed */\n@import 'wernixshell.css';\n" : css);
            ensureLine(home + "/.config/" + v + "/gtk.css", "@import 'colors.css';");
        }
        // Tell apps whether to use their dark or light look. Not when "follow system" is on, or the two would fight.
        if (Settings.theme.modeSource !== "system")
            Quickshell.execDetached(["gsettings", "set", "org.gnome.desktop.interface", "color-scheme", mode === "light" ? "prefer-light" : "prefer-dark"]);
    }
    function qt(c) {
        const file = home + "/.config/qtengine/wernixshell.colors";
        put(file, Templates.qt(c));
        // qtengine reads its colour scheme from config.json; point it at ours (the original is backed up).
        sh('f="$1/qtengine/config.json"; [ -e "$f" ] || exit 0; cp -n "$f" "$f.wernixshell.bak"; ' +
           'sed -i -E \'s|("colorScheme" *: *")[^"]*(")|\\1~/.config/qtengine/wernixshell.colors\\2|\' "$f"', [home + "/.config"]);
    }
    function hyprland(c) {
        const b = Templates.hyprBorders(c);
        Quickshell.execDetached(["hyprctl", "eval",
            `hl.config({ general = { col = { active_border = "${b.active}", inactive_border = "${b.inactive}" } } })`]);
    }

    function apply() {
        const c = Theme.tokens;
        if (!c || !c.primary) return;                    // theme not loaded yet
        if (Theme.dynamic && Object.keys(Theme.dynamicColours).length === 0) return;      // the wallpaper's colours are still being made
        if (targets.terminals) terminals(c);
        if (targets.gtk) gtk(c, Theme.themeMode);
        if (targets.qt) qt(c);
        if (targets.hyprland) hyprland(c);
    }

    // Put every file back as it was before the shell touched it, and remove what the shell generated.
    function restore() {
        const cfg = home + "/.config";
        sh('for f in "$1/kitty/kitty.conf" "$1/ghostty/config.ghostty" "$1/gtk-3.0/gtk.css" "$1/gtk-4.0/gtk.css" "$1/gtk-3.0/colors.css" "$1/gtk-4.0/colors.css" "$1/qtengine/config.json" "$1/kded5rc"; do ' +
           '[ -e "$f.wernixshell.bak" ] && cp "$f.wernixshell.bak" "$f" && rm "$f.wernixshell.bak"; done; ' +
           'grep -qs "@import .wernixshell.css" "$1/gtk-3.0/colors.css" && rm "$1/gtk-3.0/colors.css"; ' +
           'rm -f "$1/gtk-3.0/wernixshell.css" "$1/kitty/wernixshell.conf" "$1/ghostty/themes/wernixshell" "$1/qtengine/wernixshell.colors"; ' +
           'pkill -USR1 -x kitty; pkill -USR2 -x ghostty; hyprctl reload >/dev/null 2>&1; true', [cfg]);
    }

    // Wait a moment after the last change (a theme switch changes many values) before writing files.
    Timer { id: debounce; interval: 600; onTriggered: root.apply() }
    Connections {
        target: Theme
        function onTokensChanged() { debounce.restart(); }
    }
    Connections {
        target: Settings.theme
        function onTargetsChanged() { debounce.restart(); }
    }
    // A Hyprland config reload puts the border colours from hyprland.lua back, so apply ours again afterwards.
    Connections {
        target: Hyprland
        function onRawEvent(event) { if (event.name === "configreloaded") { debounce.restart(); root.layerRules(); } }
    }

    // Ask Hyprland to blur what is behind the see-through panels. (A runtime rule, applied at start and after each Hyprland
    // reload.) ignore_alpha leaves out the shade beside a drawer, which is thinner than any panel.
    function layerRules() {
        Quickshell.execDetached(["hyprctl", "eval",
            'hl.layer_rule({ match = { namespace = "wernixshell-(bar|frame|drawer|flyout|quick|popouts|osd|picker|toasts)" }, blur = true, ignore_alpha = 0.35 })']);
    }
    Component.onCompleted: layerRules()
}
