// A stack of tiles with a hairline gap. It tells the first and last visible tile to round their outer corners, so the
// group reads as one block even when some tiles are hidden.
import QtQuick

Column {
    id: group
    width: parent?.width ?? 400
    spacing: 3

    function relayout() {
        const shown = visibleChildren.filter(c => c.first !== undefined);   // only tiles have `first`
        shown.forEach((c, i) => { c.first = i === 0; c.last = i === shown.length - 1; });
    }
    onVisibleChildrenChanged: Qt.callLater(relayout)
    Component.onCompleted: Qt.callLater(relayout)
}
