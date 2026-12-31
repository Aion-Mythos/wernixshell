// The wallpaper library and the current choice.
// Files come from the wallpaper folder (shell.json: wallpaper.dir). The current wallpaper is kept in
// ~/.local/state/wernixshell/wallpaper/path.txt, the file a script can write, so changing the wallpaper from
// the terminal works too. This service also runs the slideshow and decides when a video wallpaper should pause.
// With a wallpaper each for light and dark (Settings.wallpaper.separate), path.txt still holds the one in use and pair.json,
// beside it, both. With a wallpaper for each screen (Settings.wallpaper.perScreen), `current` and path.txt are those of the
// main screen, and services/ScreenWallpapers.qml has the others.
pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config
import "../utils/WallpaperPair.js" as Pair
import "../utils/WallpaperSwap.js" as Swap
import "../utils/Wallpapers.js" as Logic

Singleton {
    id: root

    property string current: ""      // absolute path of the wallpaper in use
    property var files: []           // absolute paths in the folder, sorted by name
    property bool pickerOpen: false
    readonly property var images: files.filter(f => !isVideo(f))
    readonly property var videos: files.filter(f => isVideo(f))

    // "~/Pictures" -> "/home/you/Pictures"
    readonly property string dir: Settings.wallpaper.dir.replace(/^~/, Paths.home)
    readonly property string stateFile: Paths.state + "/wallpaper/path.txt"

    function isVideo(path) { return Logic.isVideo(path); }
    // The wallpaper of the main screen, and of all screens unless each has its own.
    function set(path) {
        show(path);
        record(path);
    }
    function record(path) {
        // A FileView does not write what it wrote last, though a script may have changed the file since: make it forget.
        if (!saving) { stateWriter.path = ""; stateWriter.path = stateFile; }
        saving = true; settle.stop();
        stateWriter.setText(path);
    }
    property bool passing: false     // `current` only fills in: what was chosen cannot be read right now
    // Every change of `current` goes through here. With `passing` it only fills in for one that is missing right now, and the
    // mode keeps the one you chose for it.
    function show(path, passing) {
        due = ""; lost = false; root.passing = passing === true;
        if (path !== current) stage();
        current = path;
        if (!passing) remember();
        ScreenWallpapers.mirror();
    }

    // ---------- by screen ----------
    // A screen's name, or "" for the main one. All of these mean the same everywhere while the screens share a wallpaper.
    function on(screen) {
        const own = ScreenWallpapers.on ? ScreenWallpapers.entry(screen) : null;
        if (!started || !own || own.now === "" || own.acting && due === "" || ScreenWallpapers.missing.includes(own.now)) return current;
        return own.now;
    }
    function setOn(path, screen) {
        if (path === "") return;
        ScreenWallpapers.admit(screen);
        if (!ScreenWallpapers.own(screen)) return set(path);
        if (path !== on(screen)) stage();
        ScreenWallpapers.put(screen, path, ScreenWallpapers.mode);
    }
    readonly property var screens: ScreenWallpapers.on ? ScreenWallpapers.plugged.map(s => s.name) : [""]
    readonly property var shown: screens.map(s => on(s))
    readonly property string focused: ScreenWallpapers.on ? Hyprland.focusedMonitor?.name ?? "" : ""       // the one a shortcut acts on
    // Another screen is the main one now: its wallpaper goes into path.txt, its pair into pair.json.
    function adopt(own) {
        if (own.now === "") return;
        due = own.now;
        record(own.now);                                         // also when its file is not there right now
        savePair({ light: own.light, dark: own.dark });
        bring(own.now);
    }

    // ---------- how a change plays (modules/wallpaper/StillWallpaper.qml) ----------
    // Decided here, so that all screens agree.
    property int corner: Math.floor(Math.random() * 4)          // where the hexagons start
    property string drawn: ""        // the transition that "random" stands for this time
    property var pointer: null       // where the circle starts: the pointer in desktop coordinates, null when unknown
    property bool locating: false    // asking Hyprland for it right now
    property var buttons: ({})       // the wallpaper button of each screen's bar, by the screen's name
    property bool staged: false      // several screens that change together play alike
    function stage() {
        if (staged) return;
        staged = true;
        Qt.callLater(unstage);
        corner = Pair.corner(corner, Math.random());
        drawn = Swap.another(drawn, Math.random());
        pointer = null;
        if (Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") && Swap.effect(Settings.wallpaper.transition, false, Settings.appearance.animations, drawn) === "circle")
            locating = locator.running = true;
    }
    function unstage() { if (due === "") staged = false; }       // one that is still being looked up belongs to the same change
    onDueChanged: if (due === "") Qt.callLater(unstage)
    Process {
        id: locator
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector { onStreamFinished: { root.pointer = Swap.point(text); root.locating = false; } }
    }
    Timer { running: root.locating; interval: 150; onTriggered: root.locating = false }        // no answer: go without
    // Where the circle starts on a screen, in its own coordinates.
    function origin(screen) {
        const button = buttons[screen.name], window = button?.visible ? button.QsWindow.window : null;
        const at = window ? button.mapToItem(null, button.width / 2, button.height / 2) : null;
        return Swap.origin(screen, pointer, at && { x: at.x + (Theme.barRight > 0 ? screen.width - window.width : 0),
                                                    y: at.y + (Theme.barAtBottom ? screen.height - window.height : 0) });
    }

    // ---------- a wallpaper each for light and dark ----------
    // Goes by the mode that was asked for, not by the colours on screen: those come later, and with the Dynamic theme they are
    // made from the wallpaper. So nothing here can set off another change of mode.
    readonly property bool separate: Settings.wallpaper.separate
    readonly property string mode: Settings.theme.mode === "light" ? "light" : "dark"
    property var pair: ({ light: "", dark: "" })
    property string due: ""          // the one that comes up as soon as its file is known to be there still
    property bool started: false     // path.txt has been read
    property string saved: ""        // what it said then

    // The wallpaper of a mode on a screen, "" when it has none (any more).
    function chosen(which, screen) {
        if (!separate || which === mode) return on(screen);
        const path = (ScreenWallpapers.own(screen) ? ScreenWallpapers.entry(screen) : pair)[which];
        return Pair.gone(path, dir, files) ? "" : path;
    }
    function setFor(which, path, screen) {
        if (!separate || which === mode) setOn(path, screen);
        else if (ScreenWallpapers.own(screen)) ScreenWallpapers.put(screen, path, which);
        else savePair(Pair.keep(pair, which, path));
    }
    function savePair(next) {
        if (next === pair) return;
        pair = next;
        pairWriter.setText(JSON.stringify(next));
        if (due === "") ScreenWallpapers.mirror();
    }
    function remember() { if (started && separate) savePair(Pair.keep(pair, mode, current)); }

    onSeparateChanged: { due = ""; remember(); }
    onModeChanged: if (started && separate) bring(Pair.due(pair, mode, current))
    function bring(path) { due = path; if (path === "") stay(); else look(); }
    function look() {
        if (due === "" || check.running) return;
        check.path = due;
        check.running = true;
    }
    // Nothing to bring up: the present wallpaper is what this mode has from now on. Unless its own could not be read, on a
    // drive that is not there now.
    function stay(missing) {
        due = "";
        if (missing) passing = true;
        if (current === "" && saved !== "") showSaved(missing); else if (!missing) remember();
        firstRun();
    }
    Process {
        id: check
        property string path
        command: ["test", "-r", path]
        onExited: code => {
            if (path !== root.due) Qt.callLater(root.look);       // called off, or another one by now
            else if (code === 0) root.set(path);
            else root.stay(true);
        }
    }
    // The first wallpaper after a start, with no transition: nothing is on screen until this has run.
    function start(text) {
        started = true;
        saved = text;
        if (current !== "") return remember();                    // chosen already
        const path = separate ? Pair.first(pair, mode, saved) : saved;
        if (path !== saved) bring(path);
        else if (path !== "") showSaved(false);
        firstRun();
    }
    function firstRun() {
        if (!started || !files.length || due !== "" || current !== "" && !lost) return;
        if (lost && files.includes(saved)) show(saved);          // it is there after all: the folder was slow
        else show(files[0], lost || separate && pair[mode] !== "");
    }
    // The one path.txt names. When its file is not there any more, the first of the folder fills in, or the desktop stays black.
    property bool lost: false
    function showSaved(passing) { show(saved, passing); there.path = saved; there.running = true; }
    Process {
        id: there
        property string path
        command: ["test", "-r", path]
        onExited: code => { if (code !== 0 && path === root.current) { root.lost = true; root.firstRun(); } }
    }

    property bool pairRead: false
    FileView {
        path: Paths.state + "/wallpaper/pair.json"
        printErrors: false
        onLoaded: { root.pair = Pair.read(text()); root.pairRead = true; }
        onLoadFailed: root.pairRead = true
    }
    FileView { id: pairWriter; path: Paths.state + "/wallpaper/pair.json"; preload: false; printErrors: false }

    // A random still wallpaper (not the current one).
    function random(screen) { move(Logic.draw(pool(images), on(screen), shown, Math.random()), screen); }

    // ---------- favourites ----------
    // Kept in favourites.json beside path.txt, a list of paths. With Settings.wallpaper.onlyFavourites the timer and Random stay with them.
    property var favourites: []
    property bool favouritesRead: false
    function isFavourite(path) { return favourites.includes(path); }
    function toggleFavourite(path) {
        if (!favouritesRead || path === "") return;
        favourites = Logic.toggled(favourites, path);
        favouriteWriter.setText(JSON.stringify(favourites, null, 1) + "\n");
    }
    function pool(list) { return Logic.pool(list, favourites, Settings.wallpaper.onlyFavourites); }
    FileView {
        path: Paths.state + "/wallpaper/favourites.json"
        printErrors: false
        onLoaded: { root.favourites = Logic.readList(text()); root.favouritesRead = true; }
        onLoadFailed: root.favouritesRead = true
    }
    FileView { id: favouriteWriter; path: Paths.state + "/wallpaper/favourites.json"; preload: false; printErrors: false }

    // Add files (copied into the wallpaper folder, never overwriting) or remove one (moved to the trash).
    function add(paths) {
        const usable = paths.filter(p => /\.(jpe?g|png|webp|mp4|webm|mkv)$/i.test(p));
        if (usable.length) Quickshell.execDetached(["sh", "-c", 'd="$1"; shift; mkdir -p "$d"; cp -n -- "$@" "$d/"', "sh", dir, ...usable]);
    }
    function remove(path) { Quickshell.execDetached(["gio", "trash", path]); }

    // Step to the next (1) or previous (-1) wallpaper, going round at the ends: among the pictures while a picture is in
    // use, among the videos while a video is. stepVideo always goes to a video.
    function step(direction, screen) { move(Logic.step(files, on(screen), direction), screen); }
    function stepVideo(direction, screen) { move(Logic.along(videos, on(screen), direction), screen); }
    function move(path, screen) { if (path !== "" && path !== on(screen)) setOn(path, screen); }
    // The video playlist: while a video is the wallpaper, move to the next one every N minutes.
    Timer {
        interval: Settings.wallpaper.videoPlaylistMinutes * 60000
        running: Settings.wallpaper.videoPlaylist && root.videos.length > 1 && root.shown.some(p => root.isVideo(p))
        repeat: true
        onTriggered: { for (const s of root.screens) if (root.isVideo(root.on(s))) root.move(Logic.along(root.pool(root.videos), root.on(s), 1), s); }
    }

    // The slideshow: every N minutes pick another still wallpaper, for each screen its own. A video wallpaper is left alone.
    Timer {
        interval: Settings.wallpaper.slideshowMinutes * 60000
        running: Settings.wallpaper.slideshow && root.images.length > 1
        repeat: true
        onTriggered: { for (const s of root.screens) if (!root.isVideo(root.on(s))) root.random(s); }
    }

    // A video wallpaper pauses when you ask, when a window is fullscreen, or on battery (each can be turned off).
    readonly property bool fullscreenActive: Hyprland.focusedWorkspace?.lastIpcObject?.hasfullscreen === true
    readonly property bool videoShouldPause: Settings.wallpaper.videoPaused
        || (Settings.wallpaper.videoPauseFullscreen && fullscreenActive)
        || (Settings.wallpaper.videoPauseBattery && UPower.onBattery === true)

    // The wallpaper folder is created first. Until it exists (or when it cannot be made) the model points at a folder that
    // never holds pictures: a FolderListModel whose folder is missing lists the directory the shell was started from
    // instead, so a first run from a folder with pictures in it picked one of those as the wallpaper.
    property bool dirReady: false
    Process {
        running: true
        command: ["mkdir", "-p", root.dir]
        onExited: code => root.dirReady = code === 0
    }
    FolderListModel {
        id: folder
        folder: root.dirReady ? Paths.url(root.dir) : Paths.url(Quickshell.shellPath("assets/fonts"))
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.mp4", "*.webm", "*.mkv"]
        showDirs: false
        // Copy the model into a plain array whenever it changes.
        onCountChanged: {
            root.files = Array.from({ length: count }, (_, i) => get(i, "filePath"));
            root.firstRun();
        }
    }

    // Older builds kept the choice in current-wallpaper.txt. Read it once, move it to path.txt, then watch path.txt.
    property bool legacyDone: false
    FileView {
        path: Paths.state + "/current-wallpaper.txt"
        printErrors: false
        onLoaded: {
            const old = text().trim();
            if (old !== "") root.set(old);
            Quickshell.execDetached(["mv", Paths.state + "/current-wallpaper.txt", Paths.state + "/current-wallpaper.txt.migrated"]);
            root.legacyDone = true;
        }
        onLoadFailed: root.legacyDone = true
    }
    FileView {
        id: stateReader
        // Only after the old file has been dealt with. With a pair the mode of this moment has to be known as well.
        path: root.legacyDone && root.pairRead && ScreenWallpapers.listRead && Settings.ready && (root.started || !root.separate || Themes.modeKnown) ? root.stateFile : ""
        printErrors: false
        watchChanges: true                               // a script may rewrite this file
        onFileChanged: if (!root.busy) reload()
        onLoaded: {
            const p = text().trim();
            if (root.busy) return;
            if (!root.started) root.start(p);
            else if (p !== "" && p !== root.current) root.show(p);
        }
        onLoadFailed: if (path !== "" && !root.started && !root.busy) root.start("")
    }
    // The shell's own changes come back through that file as well. While you scroll through wallpapers they come late, and
    // would bring an earlier one back. So the file is left alone until the last change is saved and it has been quiet for a moment,
    // then read once, in case a script wrote it meanwhile.
    property bool saving: false
    readonly property bool busy: saving || settle.running
    Timer { id: settle; interval: 300; onTriggered: stateReader.reload() }
    FileView {
        id: stateWriter
        preload: false
        printErrors: false
        onSaved: { root.saving = false; settle.restart(); }
        onSaveFailed: root.saving = false
    }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Paths.state + "/wallpaper", Paths.cache + "/thumbs"])

    function each(screen, run) {
        if (screen === "all") { for (const s of screens) run(s); return ""; }
        if (screen !== "main" && !ScreenWallpapers.plugged.some(s => s.name === screen)) return "There is no screen called " + screen + ".";
        run(screen === "main" ? "" : screen);
        return ScreenWallpapers.on || screen === "main" ? "" : "All screens share one wallpaper. Settings > Wallpapers can give each its own.";
    }

    // A path from outside is used only if there is such a file.
    property var asked: []           // [{ path, screen }]
    function ask(path, screen) { asked = asked.concat({ path, screen }); if (!asker.running) asker.next(); }
    Process {
        id: asker
        property string path
        function next() { if (root.asked.length === 0) return; path = root.asked[0].path; running = true; }
        command: ["test", "-r", path, "-a", "-f", path]
        onExited: code => {
            const mine = root.asked.filter(a => a.path === path);
            root.asked = root.asked.filter(a => a.path !== path);
            if (code === 0) mine.forEach(a => root.setOn(path, a.screen));
            else Toasts.show("warning", "Wallpaper not changed", "There is no picture at " + path.slice(0, 200));
            Qt.callLater(next);
        }
    }

    // qs -c wernixshell ipc call wallpaper random
    IpcHandler {
        target: "wallpaper"
        function togglePicker(): void { root.pickerOpen = !root.pickerOpen; }
        // On the focused screen when each has its own wallpaper, else on all.
        function random(): void { root.random(root.focused); }
        function set(path: string): void { root.ask(path, root.focused); }
        function next(): void { root.step(1, root.focused); }
        function previous(): void { root.step(-1, root.focused); }
        function nextVideo(): void { root.stepVideo(1, root.focused); }
        function previousVideo(): void { root.stepVideo(-1, root.focused); }
        function toggleFavourite(): void { root.toggleFavourite(root.on(root.focused)); }         // the one in use
        // The same on a screen you name: "DP-1", "main" or "all". They answer with what went wrong.
        function setOn(screen: string, path: string): string { return path.startsWith("/") ? root.each(screen, s => root.ask(path, s)) : "Give the full path of a picture or a video."; }
        function randomOn(screen: string): string { return root.each(screen, s => root.random(s)); }
        function nextOn(screen: string): string { return root.each(screen, s => root.step(1, s)); }
        function previousOn(screen: string): string { return root.each(screen, s => root.step(-1, s)); }
        // One line for each screen: its name, "main" or "-", its wallpaper.
        function screens(): string {
            return ScreenWallpapers.plugged.map(s => s.name + "\t" + (s.name === ScreenWallpapers.mainName ? "main" : "-") + "\t" + root.on(s.name)).join("\n");
        }
    }
}
