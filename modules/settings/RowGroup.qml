// One settings card, like a libadwaita boxed list: rounded corners (radius 12), a hairline between rows and one
// outline around all of them. It tells the first and last visible row to round their outer corners, so the group reads
// as one block even when some rows are hidden. An optional `footer` is a short dim note under the card. Group titles
// are SectionHeader items placed above the group.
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

    Rectangle {                                       // the card
        visible: col.height > 0
        width: parent.width; height: col.height
        radius: Theme.radius(12); color: SettingsState.cardFill
    }
    Column {
        id: col
        width: parent.width
        spacing: 0
        onVisibleChildrenChanged: Qt.callLater(group.relayout)
        Component.onCompleted: Qt.callLater(group.relayout)
    }
    Rectangle {                                       // the outline of the whole card
        visible: col.height > 0
        width: parent.width; height: col.height
        radius: Theme.radius(12); color: "transparent"
        border { width: 1; color: Theme.outline }
    }
    Label {
        id: footerLabel
        visible: group.footer !== ""
        anchors { left: parent.left; leftMargin: 4; right: parent.right; top: col.bottom; topMargin: 8 }
        text: group.footer; wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 12
    }
}
