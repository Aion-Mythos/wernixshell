// The scrolling list of Quick results: small group titles and result rows. `rows` comes from utils/Rows.js (one column);
// the selection is a flat item index owned by the panel.
import QtQuick
import qs.components
import qs.services

ListView {
    id: view
    property var rows: []
    property int current: 0
    property string armedKey: ""
    signal activated(int index)
    signal hovered(int index, real sx, real sy)
    signal contextRequested(int index, real x, real y)

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: rows

    // Glide instead of jump: keyboard moves and wheel notches scroll smoothly.
    NumberAnimation { id: glide; target: view; property: "contentY"; duration: Theme.dur(160); easing.type: Easing.OutCubic }
    function glideTo(y) {
        const max = Math.max(0, contentHeight - height) + originY;
        glide.stop();
        glide.from = contentY;
        glide.to = Math.max(originY, Math.min(max, y));
        glide.start();
    }
    function scrollToRow(i) {
        const before = contentY;
        positionViewAtIndex(i, ListView.Contain);
        const target = contentY;
        contentY = before;
        if (target !== before) glideTo(target);
    }
    WheelHandler {
        parent: view
        onWheel: event => view.glideTo((glide.running ? glide.to : view.contentY) - (event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * 80))
    }

    delegate: Loader {
        id: loader
        required property var modelData
        width: view.width
        sourceComponent: modelData.type === "header" ? header : cell

        Component {
            id: header
            Label {
                text: loader.modelData.title; height: 30; verticalAlignment: Text.AlignBottom
                leftPadding: 12; bottomPadding: 5
                color: Theme.textDim; font.pixelSize: 12; font.weight: Font.DemiBold
            }
        }
        Component {
            id: cell
            QuickRow {
                readonly property var entry: loader.modelData.cells[0]
                item: entry.item
                selected: entry.index === view.current
                armed: selected && view.armedKey === entry.item.key
                onActivated: view.activated(entry.index)
                onHovered: (sx, sy) => view.hovered(entry.index, sx, sy)
                onContextRequested: (x, y) => view.contextRequested(entry.index, x, y)
            }
        }
    }
}
