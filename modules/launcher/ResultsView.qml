// The scrolling results: section headers plus rows of tiles (grid view) or single rows (list view).
// `rows` comes from utils/Rows.js; the selection is a flat item index, so the view only draws it.
import QtQuick
import qs.components
import qs.services

ListView {
    id: view
    property var rows: []
    property int columns: 1             // 1 = list view, more = grid view
    property int current: 0             // selected item (flat index)
    signal activated(int index)
    signal hovered(int index)
    signal contextRequested(int index, real x, real y)

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: rows

    // Smooth scrolling: instead of jumping, glide to the new position.
    NumberAnimation { id: glide; target: view; property: "contentY"; duration: Theme.dur(180); easing.type: Easing.OutCubic }
    function glideTo(y) {
        const max = Math.max(0, contentHeight - height) + originY;
        glide.stop();
        glide.from = contentY;
        glide.to = Math.max(originY, Math.min(max, y));
        glide.start();
    }
    // Scroll so row `i` is on screen (keyboard selection). We let the view compute where it would jump to, then
    // put it back and glide there instead.
    function scrollToRow(i) {
        const before = contentY;
        positionViewAtIndex(i, ListView.Contain);
        const target = contentY;
        contentY = before;
        if (target !== before) glideTo(target);
    }
    // Mouse wheel: each notch moves a fixed distance, animated, and notches in a row add up.
    WheelHandler {
        parent: view                    // attach to the list itself, not to its scrolling content
        onWheel: event => view.glideTo((glide.running ? glide.to : view.contentY) - (event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * 80))
    }

    delegate: Loader {
        id: loader
        required property var modelData
        width: view.width
        sourceComponent: modelData.type === "header" ? header : cellRow

        Component {
            id: header
            Label { text: loader.modelData.title; height: 32; verticalAlignment: Text.AlignBottom; leftPadding: 10; bottomPadding: 5
                    color: Theme.textDim; font.pixelSize: 12; font.weight: Font.DemiBold }
        }
        Component {
            id: cellRow
            Row {
                Repeater {
                    model: loader.modelData.cells
                    delegate: Loader {
                        id: cell
                        required property var modelData
                        width: view.width / view.columns
                        // Grid view uses tiles, list view uses full-width rows.
                        sourceComponent: view.columns > 1 ? tile : listRow

                        Component {
                            id: tile
                            AppTile {
                                item: cell.modelData.item; selected: cell.modelData.index === view.current
                                onActivated: view.activated(cell.modelData.index)
                                onHovered: view.hovered(cell.modelData.index)
                                onContextRequested: (x, y) => view.contextRequested(cell.modelData.index, x, y)
                            }
                        }
                        Component {
                            id: listRow
                            ResultItem {
                                item: cell.modelData.item; selected: cell.modelData.index === view.current
                                onActivated: view.activated(cell.modelData.index)
                                onHovered: view.hovered(cell.modelData.index)
                                onContextRequested: (x, y) => view.contextRequested(cell.modelData.index, x, y)
                            }
                        }
                    }
                }
            }
        }
    }
}
