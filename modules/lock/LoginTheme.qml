// Keeps the SDDM login screen in step with the shell: whenever the theme or the lock screen's look changes, the colours
// and the look (clock style, colour, size, position, blur, dim, grain) are written to
// ~/.local/state/wernixshell/sddm-theme.conf, and the background picture's path to sddm-wallpaper.txt.
// packaging/sync-sddm.sh (root) validates and copies them, with your face, into the login theme. Nothing here needs root.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.config
import qs.services

Scope {
    id: root
    // The picture the lock screen uses as its background ("" = none: the plain colour). Videos are skipped.
    readonly property string wallpaper: Settings.lock.bgSource === "image" ? Settings.lock.bgImage
        : Settings.lock.bgSource === "wallpaper" && !Wallpapers.isVideo(Wallpapers.current) ? Wallpapers.current : ""
    // The login screen has no hexagon clocks: the nearest of its own stands in.
    readonly property string text: "[General]\nbackground=" + Theme.background + "\naccent=" + Theme.accent + "\ntext=" + Theme.text
        + "\nclockStyle=" + ({ hexagons: "stacked", dial: "analogMinimal" }[Settings.lock.clockStyle] ?? Settings.lock.clockStyle) + "\nclockInk=" + Theme.c(Settings.lock.clockColor) + "\nclockScale=" + Settings.lock.clockScale.toFixed(2)
        + "\nclockPosition=" + Settings.lock.clockPosition + "\nshowDate=" + Settings.lock.showDate
        + "\nbgBlur=" + Settings.lock.bgBlur.toFixed(2) + "\nbgDim=" + Settings.lock.bgDim.toFixed(2) + "\nbgGrain=" + Settings.lock.bgGrain.toFixed(2) + "\n"
    onTextChanged: write.restart()
    onWallpaperChanged: write.restart()
    Component.onCompleted: write.restart()
    Timer { id: write; interval: 1500; onTriggered: if (Settings.ready) { file.setText(root.text); wallFile.setText(root.wallpaper + "\n"); } }      // waits until a change settles
    FileView { id: file; path: Paths.state + "/sddm-theme.conf"; printErrors: false }
    FileView { id: wallFile; path: Paths.state + "/sddm-wallpaper.txt"; printErrors: false }
}
