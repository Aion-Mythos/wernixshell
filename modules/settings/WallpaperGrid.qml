// A wrapping grid of wallpaper tiles for a list of file paths. Tiles show small cached thumbnails, made here with ffmpeg
// from the top down: decoding every full-size picture on each visit took half a minute.
import QtQuick
import Quickshell.Io
import qs.services

Item {
    id: grid
    property var paths: []
    property var others: []                          // pictures the page shows elsewhere: they get a thumbnail as well
    property string mode: Wallpapers.mode            // "light" or "dark": what a click picks for, with a wallpaper each
    property var ready: ({})                         // thumbnail files that exist by now
    readonly property int columns: Math.max(2, Math.floor(width / 200))
    readonly property real cellWidth: (width - (columns - 1) * 12) / columns

    width: parent?.width ?? 400
    height: flow.height

    // ~/.cache/wernixshell/thumbs/<md5 of the path>.jpg
    function thumb(path) { return Paths.cache + "/thumbs/" + Qt.md5(path) + ".jpg"; }

    function thumbOf(path) { return ready[thumb(path)] ? thumb(path) : ""; }    // "" until it has been made

    readonly property var wanted: paths.concat(others.filter(p => p !== "" && !paths.includes(p)))
    onWantedChanged: { maker.running = false; Qt.callLater(() => maker.running = grid.wanted.length > 0); }
    Process {
        id: maker
        // Four at a time. Written under another name first, so a stopped run never leaves half a picture behind.
        command: ["sh", "-c", 'mkdir -p "$1"; shift; printf "%s\\0" "$@" | xargs -0 -n2 -P4 sh -c \'[ "$2" -nt "$1" ] || { nice ffmpeg -nostdin -y -loglevel error -threads 1 -i "$1" -vf thumbnail,scale=480:-2 -frames:v 1 "$2.$$.jpg" && mv "$2.$$.jpg" "$2"; }; echo "$2"\' sh',
                  "sh", Paths.cache + "/thumbs"].concat(...grid.wanted.map(p => [p, grid.thumb(p)]))
        stdout: SplitParser { onRead: file => { grid.ready[file] = true; grid.readyChanged(); } }
    }

    Flow {
        id: flow
        width: parent.width
        spacing: 12
        Repeater {
            model: grid.paths
            WallpaperTile {
                required property string modelData
                path: modelData; width: grid.cellWidth
                thumb: grid.thumbOf(modelData)
                current: Wallpapers.chosen(grid.mode) === modelData
                onPicked: Wallpapers.setFor(grid.mode, modelData)
            }
        }
    }
}
