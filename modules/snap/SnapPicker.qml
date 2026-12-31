// The layouts to choose from for the active window, as small pictures. Point at a zone and click, or use the arrows and
// Enter, or two numbers: the picture, then the zone in it. The last one takes the window back to where it was.
import QtQuick
import Quickshell
import qs.components
import qs.services
import "../../utils/Snap.js" as Logic

CutShape {
    id: picker
    property real room: 1000
    readonly property var client: SnapState.client
    readonly property int columns: 4
    readonly property real ratio: { const b = SnapState.monitor ? Logic.monitorBox(SnapState.monitor) : null; return b ? Math.max(0.5, Math.min(2.4, b.width / b.height)) : 16 / 9; }
    readonly property int pictureWidth: Math.min(ratio >= 1 ? 132 : 84, Math.floor((room - 56 - (columns - 1) * 20) / columns))
    readonly property int pictureHeight: Math.round(pictureWidth / ratio)
    readonly property bool wasTiled: Snapping.before[client?.address]?.tiled ?? true
    readonly property var cards: SnapState.layouts.concat({ id: "back", label: wasTiled ? "Back to tiled" : "Back to its place", zones: [], glyph: wasTiled ? "grid_view" : "undo" })
    // Every zone of every picture, where its middle is; the arrows go from one to the next.
    readonly property var targets: {
        const all = [];
        cards.forEach((c, card) => (c.zones.length ? c.zones.map(z => Logic.zones[z].unit) : [[0, 0, 1, 1]]).forEach((u, zone) => all.push(
            { card, zone, x: (card % columns) * 1.3 + u[0] + u[2] / 2, y: Math.floor(card / columns) * 1.6 + u[1] + u[3] / 2 })));
        return all;
    }
    property int selected: 0                     // in `targets`
    property int awaited: -1                     // the picture chosen by a number, while its second number is awaited
    readonly property bool canGoBack: client?.floating ?? false

    function reset() {                           // start on the zone the window is in, or the first one
        awaited = -1; rest = null;
        const client = SnapState.client, monitor = SnapState.monitor;
        selected = Math.max(0, targets.findIndex(t => cards[t.card].zones.length && client.floating && Logic.same(Snapping.rect(cards[t.card].zones[t.zone], monitor), client)));
    }
    function select(card, zone) { const i = targets.findIndex(t => t.card === card && t.zone === zone); if (i >= 0) selected = i; }
    function choose(card, zone) {
        const c = cards[card];
        if (c.zones.length) SnapState.choose(c, c.zones[zone]); else if (canGoBack) SnapState.back();
    }
    function digit(n) {
        const hit = Logic.press(awaited, n, cards.map(c => c.zones.length || 1));
        if (!hit) return;
        select(hit.card, Math.max(0, hit.zone));
        if (hit.zone < 0) awaited = hit.card; else choose(hit.card, hit.zone);
    }
    function move(dx, dy) { awaited = -1; selected = Logic.step(targets, selected, dx, dy); }

    // The pointer selects once it has really moved: it may just happen to be where the panel comes up.
    property var rest: null
    function point(card, zone, where) {
        if (rest === null) rest = where;
        if (Math.abs(where.x - rest.x) + Math.abs(where.y - rest.y) < 4) return;
        rest = where;
        select(card, zone);
    }

    width: grid.width + 56; height: grid.y + grid.height + 20
    fill: Theme.panel
    topLeft: 28; bottomRight: 28
    Accessible.role: Accessible.List
    Accessible.name: "Where to place " + title.text
    focus: true
    Keys.onPressed: event => {
        const key = event.key;
        if (key === Qt.Key_Escape) SnapState.open = false;
        else if (key === Qt.Key_Left) move(-1, 0);
        else if (key === Qt.Key_Right) move(1, 0);
        else if (key === Qt.Key_Up) move(0, -1);
        else if (key === Qt.Key_Down) move(0, 1);
        else if (key === Qt.Key_Tab || key === Qt.Key_Backtab) { awaited = -1; selected = (selected + (key === Qt.Key_Tab ? 1 : targets.length - 1)) % targets.length; }
        else if (key === Qt.Key_Return || key === Qt.Key_Enter || key === Qt.Key_Space) { if (!event.isAutoRepeat) choose(targets[selected].card, targets[selected].zone); }
        else if (key >= Qt.Key_1 && key <= Qt.Key_9) { if (!event.isAutoRepeat) digit(key - Qt.Key_0); }
        // The same keys where digits need Shift, as on a French keyboard: 10 is the scan code of the first.
        else if (event.nativeScanCode >= 10 && event.nativeScanCode <= 18) { if (!event.isAutoRepeat) digit(event.nativeScanCode - 9); }
        else return;
        event.accepted = true;
    }
    MouseArea { anchors.fill: parent }           // clicks between the pictures must not close it

    AppIcon {
        id: icon
        x: 28; y: 22; size: 28; width: size; height: size
        readonly property var entry: picker.client?.class ? DesktopEntries.heuristicLookup(picker.client.class) : null
        iconName: entry?.icon ?? (picker.client?.class ?? "").toLowerCase(); label: title.text
    }
    Column {
        anchors { left: icon.right; leftMargin: 12; right: parent.right; rightMargin: 28; verticalCenter: icon.verticalCenter }
        Label {
            id: title
            width: parent.width
            text: picker.client?.title || picker.client?.class || "Window"; textFormat: Text.PlainText; elide: Text.ElideRight; maximumLineCount: 1
            font.pixelSize: 15; font.weight: Font.DemiBold
        }
        Label {
            width: parent.width; elide: Text.ElideRight
            text: picker.awaited >= 0 ? "Now the number of the zone" : "Arrows and Enter, or the number of a layout"
            font.pixelSize: 12; color: Theme.textDim
        }
    }
    Grid {
        id: grid
        x: 28; y: 70
        columns: picker.columns; columnSpacing: 20; rowSpacing: 14
        Repeater {
            model: picker.cards
            SnapCard {
                required property var modelData
                required property int index
                label: modelData.label; zones: modelData.zones; glyph: modelData.glyph ?? ""
                number: index + 1
                enabled: modelData.id !== "back" || picker.canGoBack
                pictureWidth: picker.pictureWidth; pictureHeight: picker.pictureHeight
                selected: picker.targets[picker.selected]?.card === index ? picker.targets[picker.selected].zone : -1
                numbered: picker.awaited === index
                onPointed: (zone, where) => { picker.awaited = -1; picker.point(index, zone, where); }
                onChosen: zone => picker.choose(index, zone)
            }
        }
    }
}
