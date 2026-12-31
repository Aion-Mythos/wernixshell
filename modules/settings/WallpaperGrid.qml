// A wrapping grid of wallpaper tiles for a list of file paths. Tiles show small cached thumbnails, made here with ffmpeg
// from the top down: decoding every full-size picture on each visit took half a minute.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.services
import "../../utils/Fuzzy.js" as Fuzzy
import "../../utils/Wallpapers.js" as Logic

Item {
    id: grid
    property var paths: []
    property string query: ""                        // show only what matches this,
    property bool starred: false                     // or only favourites
    readonly property var shown: Logic.matching(starred ? paths.filter(p => Wallpapers.isFavourite(p)) : paths, query, Fuzzy.score)
    property var others: []                          // pictures the page shows elsewhere: they get a thumbnail as well
    property string mode: Wallpapers.mode            // "light" or "dark": what a click picks for, with a wallpaper each
    property string screen: ""                       // and the screen it picks for, "" while they share a wallpaper
    property var ready: ({})                         // thumbnail files that exist by now
    readonly property int columns: Math.max(2, Math.floor(width / 200))
    readonly property real cellWidth: (width - (columns - 1) * 12) / columns

    width: parent?.width ?? 400
    height: shown.length ? Math.ceil(shown.length / columns) * (Math.round(cellWidth * 9 / 16) + 12) - 12 : paths.length ? 64 : 0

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
        stdout: SplitParser { onRead: file => { grid.ready[file] = true; if (!batch.running) batch.start(); } }
    }

    // Every tile looks again at each change, so with a thousand files they are told ten times a second, not at every line.
    Timer { id: batch; interval: 100; onTriggered: grid.readyChanged() }
    // Only the tiles down to two pages below what you see, a few at a time: a thousand at once would stop the shell for seconds.
    property int made: 36
    property Item page: null                         // the scrolling page around this grid
    Component.onCompleted: { let p = parent; while (p && p.contentY === undefined) p = p.parent; page = p; }
    function below() { return page ? mapToItem(page, 0, 0).y + (made / columns - 1) * (cellWidth * 9 / 16 + 12) < 3 * page.height : true; }
    Timer { running: grid.made < grid.shown.length; repeat: true; interval: 50; onTriggered: if (grid.below()) grid.made += 12 }
    readonly property string chosen: Wallpapers.chosen(mode, screen)

    Label {
        visible: grid.paths.length > 0 && grid.shown.length === 0
        y: 24; width: parent.width; elide: Text.ElideRight; color: Theme.textDim; textFormat: Text.PlainText
        text: grid.query.trim() !== "" ? "Nothing matches \u201c" + grid.query.trim() + "\u201d" + (grid.starred ? " among your favourites." : ".")
                                       : "No favourites yet. Point at a picture and press its star."
    }
    Flow {
        id: flow
        width: parent.width
        spacing: 12
        Repeater {
            model: ScriptModel { values: grid.shown.slice(0, grid.made) }           // keeps the tiles, and their pictures, while you type
            WallpaperTile {
                required property string modelData
                path: modelData; width: grid.cellWidth
                readonly property string file: grid.thumb(modelData)
                thumb: grid.ready[file] ? file : ""
                current: grid.chosen === modelData
                onPicked: Wallpapers.setFor(grid.mode, modelData, grid.screen)
            }
        }
    }
}
