// The one scrolling list of Quick results: no groups, no headers, best match first. About eight rows show; the rest scroll.
// The selection (`current`) and the Tab focus on its action buttons belong to the tongue; this only draws and reports.
import QtQuick
import qs.components
import qs.services

ListView {
    id: view
    property var items: []
    property int current: 0
    property int actionFocus: -1
    property string armedKey: ""
    property string keyHeld: ""
    signal confirmed(int index)
    signal activated(int index)
    signal actionTriggered(int index, string id)
    signal hovered(int index, real sx, real sy)

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    model: items

    // Glide instead of jump: keyboard moves and wheel notches scroll smoothly.
    NumberAnimation { id: glide; target: view; property: "contentY"; duration: Theme.dur(150); easing.type: Easing.OutCubic }
    function glideTo(y) {
        const max = Math.max(0, contentHeight - height) + originY;
        glide.stop();
        glide.from = contentY;
        glide.to = Math.max(originY, Math.min(max, y));
        glide.start();
    }
    function scrollTo(i) {
        const before = contentY;
        positionViewAtIndex(i, ListView.Contain);
        const target = contentY;
        contentY = before;
        if (target !== before) glideTo(target);
    }
    function toTop() { glide.stop(); positionViewAtBeginning(); }
    WheelHandler {
        parent: view
        onWheel: event => view.glideTo((glide.running ? glide.to : view.contentY) - (event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 120 * 80))
    }

    delegate: QuickRow {
        required property var modelData
        required property int index
        width: view.width
        item: modelData
        selected: index === view.current
        armed: selected && view.armedKey === modelData.key
        keyDown: view.keyHeld === modelData.key
        onConfirmed: view.confirmed(index)
        actionFocus: selected ? view.actionFocus : -1
        onActivated: view.activated(index)
        onActionTriggered: id => view.actionTriggered(index, id)
        onHovered: (sx, sy) => view.hovered(index, sx, sy)
    }
}
