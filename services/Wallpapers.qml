// The wallpaper library and the current choice.
// Files come from the wallpaper folder (shell.json: wallpaper.dir). The current wallpaper is kept in
// ~/.local/state/wernixshell/wallpaper/path.txt, the file a script can write, so changing the wallpaper from
// the terminal works too. This service also runs the slideshow and decides when a video wallpaper should pause.
pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Services.UPower
import qs.config

Singleton {
    id: root

    property string current: ""      // absolute path of the wallpaper in use
    property var files: []           // absolute paths in the folder, sorted by name
    property bool pickerOpen: false
    // The live wallpaper's transport: VideoWallpaper reports where it is, and listens for seek / restart requests.
    property real videoPosition: 0                // seconds into the video
    property real videoDuration: 0
    signal seekRequested(real fraction)           // 0..1
    signal restartRequested()
    property string previewPath: ""    // a video being tested in Settings > Live wallpapers (not set as the wallpaper)
    readonly property var images: files.filter(f => !isVideo(f))
    readonly property var videos: files.filter(f => isVideo(f))

    // "~/Pictures" -> "/home/you/Pictures"
    readonly property string dir: Settings.wallpaper.dir.replace(/^~/, Paths.home)
    readonly property string stateFile: Paths.state + "/wallpaper/path.txt"

    function isVideo(path) { return /\.(mp4|webm|mkv)$/i.test(path); }
    function set(path) { current = path; stateWriter.setText(path); }

    // Favourites (stored in shell.json as a list of paths).
    function isFavourite(path) { return Settings.wallpaper.favourites.includes(path); }
    function toggleFavourite(path) {
        const favs = Settings.wallpaper.favourites.filter(p => p !== path);
        if (favs.length === Settings.wallpaper.favourites.length) favs.push(path);
        Settings.set("wallpaper", "favourites", favs);
    }

    // A random still wallpaper (not the current one), from your favourites or from all images.
    function random(favouritesOnly) {
        const pool = (favouritesOnly ? images.filter(p => isFavourite(p)) : images).filter(p => p !== current);
        if (pool.length) set(pool[Math.floor(Math.random() * pool.length)]);
    }

    // Add files (copied into the wallpaper folder, never overwriting) or remove one (moved to the trash).
    function add(paths) {
        const usable = paths.filter(p => /\.(jpe?g|png|webp|mp4|webm|mkv)$/i.test(p));
        if (usable.length) Quickshell.execDetached(["sh", "-c", 'd="$1"; shift; mkdir -p "$d"; cp -n -- "$@" "$d/"', "sh", dir, ...usable]);
    }
    function remove(path) {
        Quickshell.execDetached(["gio", "trash", path]);
        if (isFavourite(path)) toggleFavourite(path);
    }

    // Step to the next / previous video (wraps around), or a random other one.
    function stepVideo(dir) {
        if (videos.length === 0) return;
        const i = videos.indexOf(current);
        set(videos[((i < 0 ? 0 : i + dir) + videos.length) % videos.length]);
    }
    function randomVideo() {
        const pool = videos.filter(p => p !== current);
        if (pool.length) set(pool[Math.floor(Math.random() * pool.length)]);
    }
    // The video playlist: while a video is the wallpaper, move to the next one every N minutes.
    Timer {
        interval: Settings.wallpaper.videoPlaylistMinutes * 60000
        running: Settings.wallpaper.videoPlaylist && root.videos.length > 1 && root.isVideo(root.current)
        repeat: true
        onTriggered: root.stepVideo(1)
    }

    // The slideshow: every N minutes pick another still wallpaper. A video wallpaper is left alone.
    Timer {
        interval: Settings.wallpaper.slideshowMinutes * 60000
        running: Settings.wallpaper.slideshow && root.images.length > 1
        repeat: true
        onTriggered: if (!root.isVideo(root.current)) root.random(Settings.wallpaper.slideshowFavourites)
    }

    // A video wallpaper pauses when you ask, when a window is fullscreen, or on battery (each can be turned off).
    readonly property bool fullscreenActive: Hyprland.focusedWorkspace?.lastIpcObject?.hasfullscreen === true
    readonly property bool videoShouldPause: Settings.wallpaper.videoPaused
        || (Settings.wallpaper.videoPauseFullscreen && fullscreenActive)
        || (Settings.wallpaper.videoPauseBattery && UPower.onBattery)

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
        folder: root.dirReady ? "file://" + root.dir : "file://" + Quickshell.shellPath("assets/fonts")
        nameFilters: ["*.jpg", "*.jpeg", "*.png", "*.webp", "*.mp4", "*.webm", "*.mkv"]
        showDirs: false
        // Copy the model into a plain array whenever it changes.
        onCountChanged: {
            root.files = Array.from({ length: count }, (_, i) => get(i, "filePath"));
            if (root.current === "" && root.files.length) root.current = root.files[0];   // first run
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
        path: root.legacyDone ? root.stateFile : ""     // only after the old file has been dealt with
        printErrors: false
        watchChanges: true                               // a script may rewrite this file
        onFileChanged: reload()
        onLoaded: { const p = text().trim(); if (p !== "" && p !== root.current) root.current = p; }
    }
    FileView { id: stateWriter; path: root.stateFile; printErrors: false }

    Component.onCompleted: Quickshell.execDetached(["mkdir", "-p", Paths.state + "/wallpaper", Paths.cache + "/thumbs"])

    // qs -c wernixshell ipc call wallpaper random
    IpcHandler {
        target: "wallpaper"
        function togglePicker(): void { root.pickerOpen = !root.pickerOpen; }
        function random(): void { root.random(false); }
        function set(path: string): void { root.set(path); }
        function nextVideo(): void { root.stepVideo(1); }
        function previousVideo(): void { root.stepVideo(-1); }
        function preview(path: string): void { root.previewPath = path; }          // test a video without setting it ("" closes)
    }
}
