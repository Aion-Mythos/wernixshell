// What is behind the dashboard, over the see-through panel: nothing ("glass"), a honeycomb whose cells light up where the
// pointer goes, or the cover of the song, blurred. On top of it, hexagons along the bottom that move with the music.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import Quickshell.Services.Mpris
import qs.components
import qs.config
import qs.services

Item {
    id: back
    property url cover
    readonly property string kind: Settings.dashboard.background
    clip: true

    Image {
        id: art
        anchors.fill: parent
        source: back.kind === "cover" ? back.cover : ""
        sourceSize: Qt.size(320, 320); fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false
        visible: false
    }
    MultiEffect { anchors.fill: parent; visible: art.status === Image.Ready; source: art; autoPaddingEnabled: false; blurEnabled: true; blur: 1; blurMax: 64; opacity: 0.45 }

    Item {
        id: comb
        anchors.fill: parent
        visible: back.kind === "honeycomb"
        readonly property real cell: 112
        readonly property real across: cell * 0.866
        readonly property real down: cell * 0.75
        // The middle of the cell in a row and column; every other row is half a cell further.
        function middle(row, column) { return Qt.point((column + (row % 2 ? 0.5 : 0)) * across, row * down); }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"; strokeColor: Qt.alpha(Theme.accent, 0.13); strokeWidth: 1.5
                PathMultiline {
                    // Each cell draws its three upper left sides, so no side is drawn twice.
                    paths: {
                        const out = [], r = comb.cell / 2, h = comb.across / 2;
                        for (let row = 0; row * comb.down < comb.height + comb.cell; row++)
                            for (let column = 0; column * comb.across < comb.width + comb.cell; column++) {
                                const m = comb.middle(row, column);
                                out.push([Qt.point(m.x - h, m.y + r / 2), Qt.point(m.x - h, m.y - r / 2), Qt.point(m.x, m.y - r), Qt.point(m.x + h, m.y - r / 2)]);
                            }
                        return out;
                    }
                }
            }
        }
        HoverHandler {
            property string last: ""
            property int next: 0
            onPointChanged: {
                const p = point.position, row = Math.round(p.y / comb.down), column = Math.round(p.x / comb.across - (row % 2 ? 0.5 : 0)), key = row + " " + column;
                if (!hovered || key === last) return;
                last = key;
                trail.itemAt(next).light(comb.middle(row, column));
                next = (next + 1) % trail.count;
            }
        }
        Repeater {      // the cells the pointer went through, each fading by itself
            id: trail
            model: 12
            Hex {
                id: lit
                function light(at) { x = at.x - width / 2; y = at.y - height / 2; fade.restart(); }
                size: comb.cell - 6; fill: Theme.accent; opacity: 0
                NumberAnimation { id: fade; target: lit; property: "opacity"; from: 0.28; to: 0; duration: Theme.dur(1400); easing.type: Theme.ease }
            }
        }
    }

    Row {      // columns of small hexagons, each filled as high as its part of the sound
        id: waves
        readonly property bool on: Settings.dashboard.waves && DashboardState.showing && Mpris.players.values.some(p => p.isPlaying)
        readonly property real cell: back.width / feed.bars / 0.866
        readonly property int rows: 8
        anchors.bottom: parent.bottom
        opacity: on ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.dur(400); easing.type: Theme.ease } }
        CavaFeed { id: feed; bars: 64; active: waves.on }
        Repeater {
            model: waves.on ? feed.bars : 0
            Item {
                required property int index
                width: waves.cell * 0.866; height: waves.rows * waves.cell
                Item {
                    anchors.bottom: parent.bottom
                    width: parent.width; height: parent.height * (feed.values[parent.index] ?? 0)
                    clip: true
                    Shape {
                        anchors.bottom: parent.bottom
                        width: parent.width; height: waves.rows * waves.cell
                        ShapePath {
                            fillColor: Qt.alpha(Theme.accent, 0.22); strokeWidth: -1
                            PathMultiline {
                                paths: {
                                    const out = [], r = waves.cell / 2 - 1.5, h = r * 0.866, x = waves.cell * 0.433;
                                    for (let i = 0; i < waves.rows; i++) {
                                        const y = (i + 0.5) * waves.cell;
                                        out.push([Qt.point(x, y - r), Qt.point(x + h, y - r / 2), Qt.point(x + h, y + r / 2), Qt.point(x, y + r), Qt.point(x - h, y + r / 2), Qt.point(x - h, y - r / 2), Qt.point(x, y - r)]);
                                    }
                                    return out;
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
