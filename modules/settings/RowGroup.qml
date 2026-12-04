// One settings card: a stack of rows with a hairline between them and one rounded outline around all of them, like the
// grouped lists in GNOME Settings and macOS System Settings. It tells the first and last visible row to round their
// outer corners, so the group reads as one block even when some rows are hidden. An optional `footer` is a short note
// under the card.
import QtQuick
import qs.components
import qs.services

Item {
    id: group
    default property alias content: col.data
    property string footer: ""
    width: parent?.width ?? 400
    implicitHeight: col.height + (footerLabel.visible ? footerLabel.height + 6 : 0)
    height: implicitHeight

    function relayout() {
        const shown = col.visibleChildren.filter(c => c.first !== undefined);   // only rows have `first`
        shown.forEach((c, i) => { c.grouped = true; c.first = i === 0; c.last = i === shown.length - 1; });
    }

    Column {
        id: col
        width: parent.width
        spacing: 1                                    // the hairline: the window shows through
        onVisibleChildrenChanged: Qt.callLater(group.relayout)
        Component.onCompleted: Qt.callLater(group.relayout)
    }
    Rectangle {                                       // the outline of the whole card
        anchors { left: parent.left; right: parent.right; top: parent.top }
        height: col.height
        radius: Theme.radius(16); color: "transparent"
        border { width: Math.max(1, Theme.borderWidth); color: Qt.alpha(Theme.text, 0.10) }
    }
    Label {
        id: footerLabel
        visible: group.footer !== ""
        anchors { left: parent.left; leftMargin: 10; right: parent.right; top: col.bottom; topMargin: 6 }
        text: group.footer; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 12
    }
}
