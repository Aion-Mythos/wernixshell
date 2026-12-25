// A group of rows: flat lines, separated by hairlines. It tells the last visible row to leave its hairline out, also
// when some rows are hidden. An optional `footer` is a short dim note under the group. Group titles are SectionHeader
// items placed above it.
import QtQuick
import qs.components
import qs.services

Item {
    id: group
    default property alias content: col.data
    property string footer: ""
    width: parent?.width ?? 400
    implicitHeight: col.height + (footerLabel.visible ? footerLabel.height + 8 : 0)
    height: implicitHeight

    function relayout() {
        const shown = col.visibleChildren.filter(c => c.first !== undefined);   // only rows have `first`
        shown.forEach((c, i) => { c.grouped = true; c.first = i === 0; c.last = i === shown.length - 1; });
    }

    Column {
        id: col
        width: parent.width
        spacing: 0
        onVisibleChildrenChanged: Qt.callLater(group.relayout)
        Component.onCompleted: Qt.callLater(group.relayout)
    }
    Label {
        id: footerLabel
        visible: group.footer !== ""
        anchors { left: parent.left; leftMargin: 16; right: parent.right; top: col.bottom; topMargin: 8 }
        text: group.footer; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 13
    }
}
