// A row of window tiles that shrink together until they fit in `room`; with more windows than that it scrolls: with the
// wheel, or by itself to the selected one. Arrows at its ends show that there is more.
import QtQuick
import Quickshell
import qs.components
import qs.services
import "../../utils/Windows.js" as Logic

Flickable {
    id: row
    property var windows: []                     // [{ address, toplevel }]
    property real room: 800
    property int maxHeight: 200                  // of a picture
    property int minHeight: 80
    property int minWidth: 150
    property int selected: -1
    property bool live: false
    property bool roomy: false
    property bool wheels: true                   // the wheel scrolls the row
    signal chosen(string address)
    signal closeAsked(string address)
    signal pointed(int index, point where)

    readonly property int pad: 8
    readonly property var layout: Logic.fit(windows.map(w => { const s = w.toplevel.lastIpcObject?.size; return s ? s[0] / s[1] : 0; }),
                                            { room, max: maxHeight, min: minHeight, minWidth, gap: tiles.spacing, pad: 2 * pad })

    width: Math.min(room, layout.total); height: layout.height + (roomy ? 52 : 36) + pad
    contentWidth: layout.total; contentHeight: height
    interactive: false
    clip: true

    property real goal: 0                        // where it scrolls to; contentX is on its way there
    contentX: goal
    function scrollTo(x) { goal = Math.max(0, Math.min(Math.max(0, layout.total - Math.min(room, layout.total)), x)); }
    function reveal() {                          // the selected tile, with a piece of its neighbours
        if (selected < 0 || selected >= layout.widths.length || room <= 0) return;
        const from = layout.widths.slice(0, selected).reduce((x, w) => x + w + 2 * pad + tiles.spacing, 0), to = from + layout.widths[selected] + 2 * pad;
        const view = Math.min(room, layout.total);
        if (from - 48 < goal) scrollTo(from - 48); else if (to + 48 > goal + view) scrollTo(to + 48 - view);
    }
    onSelectedChanged: reveal()
    onLayoutChanged: { scrollTo(goal); reveal(); }
    Behavior on contentX { enabled: row.live; NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }

    WheelHandler {
        enabled: row.wheels
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => row.scrollTo(row.goal - (e.angleDelta.y || e.angleDelta.x))
    }

    Row {
        id: tiles
        spacing: 12
        Repeater {
            model: ScriptModel { values: row.windows; objectProp: "address" }
            WindowTile {
                required property var modelData
                required property int index
                toplevel: modelData.toplevel
                width: (row.layout.widths[index] ?? 0) + 2 * row.pad
                pictureHeight: row.layout.height
                roomy: row.roomy
                selected: index === row.selected
                shown: x + width > row.contentX && x < row.contentX + row.width
                live: row.live && shown
                onChosen: row.chosen(modelData.address)
                onCloseAsked: row.closeAsked(modelData.address)
                onPointed: where => row.pointed(index, where)
            }
        }
    }
    Repeater {
        parent: row                              // these stand still while the tiles move
        model: [{ icon: "chevron_left", left: true }, { icon: "chevron_right", left: false }]
        Rectangle {
            required property var modelData
            z: 2; width: 28; height: row.height
            x: modelData.left ? 0 : row.width - width
            visible: modelData.left ? row.contentX > 1 : row.contentX < row.contentWidth - row.width - 1
            color: Theme.panel
            Icon { anchors.centerIn: parent; text: parent.modelData.icon; size: 22; color: Theme.text }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: row.scrollTo(row.goal + (parent.modelData.left ? -1 : 1) * row.width * 0.7) }
        }
    }
}
