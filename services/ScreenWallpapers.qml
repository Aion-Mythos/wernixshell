// A wallpaper for each screen (Settings.wallpaper.perScreen), the part of Wallpapers that knows which screen has which.
// One screen is the main one. Its wallpaper is Wallpapers.current, so path.txt, the Dynamic theme and the login screen go by
// it, and it does not change when you move to another screen. While the main screen is not plugged in another stands in.
// All others, also those that are unplugged, are kept in ~/.local/state/wernixshell/wallpaper/screens.json; the rules are in
// utils/WallpaperScreens.js. Everything else asks Wallpapers: Wallpapers.on(screen), Wallpapers.setOn(path, screen).
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import qs.config
import "../utils/WallpaperScreens.js" as Logic

Singleton {
    id: root

    readonly property bool on: Settings.wallpaper.perScreen
    property var list: []
    property bool listRead: false
    // Hyprland's description names maker, model and serial number. It calls the screen it makes up while none is plugged in FALLBACK.
    readonly property var plugged: Quickshell.screens.filter(s => s.name !== "" && s.name !== "FALLBACK")
        .map(s => ({ name: s.name, id: Hyprland.monitors.values.find(m => m.name === s.name)?.description ?? "", x: s.x, y: s.y }))
    readonly property var places: Logic.places(list, plugged)
    readonly property string mainName: { const i = places.findIndex(p => list[p]?.acting); return i < 0 ? "" : plugged[i].name; }
    readonly property var common: ({ now: Wallpapers.current, light: Wallpapers.pair.light, dark: Wallpapers.pair.dark })
    readonly property string mode: Wallpapers.separate ? Wallpapers.mode : ""        // "" without a pair

    function placeOf(screen) { return places[plugged.findIndex(s => s.name === screen)] ?? -1; }
    function entry(screen) { return list[placeOf(screen)] ?? null; }
    // Whether this screen has a wallpaper of its own: not the main one, nor an unknown one.
    function own(screen) { const e = on ? entry(screen) : null; return e !== null && !e.acting; }

    // A screen that was plugged in a moment ago has no place yet.
    function admit(screen) { if (on && entry(screen) === null && plugged.some(s => s.name === screen)) arrange(); }
    function put(screen, path, which) {
        missing = missing.filter(p => p !== path);
        save(Logic.put(list, placeOf(screen), path, which, which !== mode));
    }
    function setMain(screen) { save(Logic.setMain(list, placeOf(screen))); arrange(); }
    // The main screen's place follows the current wallpaper, except while that is still being looked up.
    function mirror() { if (on && Wallpapers.started && Wallpapers.current !== "" && Wallpapers.due === "") save(Logic.mirror(list, Wallpapers.passing ? Wallpapers.pair : common)); }
    function save(next) {
        if (next === list) return;
        list = next;
        writer.setText(JSON.stringify(next, null, 1) + "\n");
    }

    // Give every screen its place. When another one becomes the main one its wallpaper becomes the current one.
    function arrange() {
        if (!on || !listRead || !Wallpapers.started || Wallpapers.current === "") return;
        mirror();
        const before = list;
        save(Logic.arrange(list, plugged, common));
        const now = Logic.handover(before, list);
        if (mode !== "") save(Logic.inMode(list, mode));
        if (now) Wallpapers.adopt(now); else mirror();
        look();
    }
    onOnChanged: arrange()
    Connections {
        target: Wallpapers
        function onStartedChanged() { if (root.on && root.mode !== "") root.save(Logic.inMode(root.list, root.mode)); settle.restart(); }
        function onSeparateChanged() { if (Wallpapers.separate) root.save(Logic.keepMode(root.list, Wallpapers.mode)); }
        function onModeChanged() {
            if (!root.on || !Wallpapers.separate) return;
            const next = Logic.inMode(root.list, Wallpapers.mode);
            if (next.some((e, i) => e.now !== root.list[i].now)) Wallpapers.stage();
            root.save(next);
            root.look();
        }
    }
    // Not at once: a screen that wakes up is gone for a moment, and the description of a new one comes after its name.
    onPluggedChanged: settle.restart()
    Timer { id: settle; interval: 1500; onTriggered: root.arrange() }

    // Wallpapers whose file cannot be read (deleted, or on a disk that is not there): the common one shows instead, and the
    // choice is kept.
    property var missing: []
    function look() { if (check.running) check.again = true; else check.running = true; }
    Process {
        id: check
        property bool again: false
        command: ["sh", "-c", 'for f; do [ -r "$f" ] || printf "%s\\n" "$f"; done', "sh"].concat(root.list.filter(e => !e.acting && e.now !== "").map(e => e.now))
        stdout: StdioCollector { onStreamFinished: root.missing = text.split("\n").filter(l => l !== "") }
        onExited: if (again) { again = false; Qt.callLater(root.look); }
    }

    FileView {
        path: Paths.state + "/wallpaper/screens.json"
        printErrors: false
        onLoaded: { root.list = Logic.read(text()); root.listRead = true; }
        onLoadFailed: root.listRead = true
    }
    FileView { id: writer; path: Paths.state + "/wallpaper/screens.json"; preload: false; printErrors: false }
}
