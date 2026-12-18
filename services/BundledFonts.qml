// Loads the bundled fonts (assets/fonts) the shell needs now, and each further one the first time a setting calls
// for it: a desktop clock style or clock font, the dashboard typefaces, the lock screen. Before, shell.qml loaded
// all of them at startup. Loading a file registers its family with Qt. Text that already asks for that family is laid
// out again only at its window's next repaint, so each font must load before its text first shows, or together with
// the setting that changes the text's family (which repaints anyway). The desktop clock, whose fonts wait for
// shell.json, fades in once it is read, which repaints it. A font once loaded stays loaded until the shell exits.
// The family -> file list is in utils/Fonts.js; tests/fonts.test.mjs checks it.
pragma Singleton
import QtQuick
import Quickshell
import qs.config
import "../utils/Fonts.js" as FontFiles

Singleton {
    id: root

    // The families in use. Until shell.json is read only the ones the bar shows at once (main, clock, monospace,
    // icons, and the script face of its date); the rest wait for your settings so a default you changed is not
    // loaded for nothing. Whatever shows before shell.json is read must be in this first list (see above).
    readonly property var families: {
        const f = [Theme.font, Theme.fontClock, Theme.fontMono, Theme.fontIcons, Theme.fontScript];
        if (!Settings.ready) return f;
        // The dashboard typefaces, or the main font again when they are off (Settings > Fonts).
        f.push(Theme.fontDisplay, Theme.fontSerif, Theme.fontScript, Theme.fontHeading, Theme.fontWide, Theme.fontCity, Theme.fontLight, Theme.fontDramatic);
        f.push(Theme.fontPoster);                                                // the About page title: loaded before Settings opens
        if (Settings.lock.enabled) f.push(Theme.fontSub);                       // the lock screen, ready before it is needed
        if (Settings.desktop.clock)
            f.push(...FontFiles.clockFamilies(Settings.desktop.clockStyle, Settings.desktop.clockFont, {
                poster: Theme.fontPoster, sub: Theme.fontSub, tech: Theme.fontTech, dots: Theme.fontDots,
                clock: Theme.fontClock, heading: Theme.fontHeading, script: Theme.fontScript }));
        return f;
    }

    property var seen: ({})              // file -> true, for every file already handed to a FontLoader
    function load(): void {
        for (const file of FontFiles.filesFor(root.families)) {
            if (root.seen[file]) continue;
            root.seen[file] = true;
            loaded.append({ file: file });
        }
    }
    onFamiliesChanged: load()
    Component.onCompleted: load()

    // Only ever appended to, so a new font adds one FontLoader and leaves the others alone.
    ListModel { id: loaded }
    Instantiator {
        model: loaded
        delegate: FontLoader {
            required property string file
            source: Quickshell.shellPath("assets/fonts/" + file + ".woff2")
        }
    }
}
