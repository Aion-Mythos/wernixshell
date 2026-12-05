// One cluster of the bar preview: a few small icons or a text, in a capsule (or bare, when the bar style draws one
// backing for everything). Used by BarPreview.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: group
    property var items: []                 // icon names, or one "text:12:34" entry
    property bool vertical: false
    property bool capsule: true
    readonly property int pad: 8
    width: (vertical ? 24 : flow.implicitWidth + pad * 2)
    height: (vertical ? flow.implicitHeight + pad * 2 : 24)
    radius: height < width ? height / 2 : width / 2
    color: capsule ? Theme.panel : "transparent"
    border { width: capsule ? Theme.borderWidth : 0; color: Theme.outline }

    Grid {
        id: flow
        anchors.centerIn: parent
        flow: group.vertical ? Grid.TopToBottom : Grid.LeftToRight
        rows: group.vertical ? group.items.length : 1
        columns: group.vertical ? 1 : group.items.length
        spacing: 8
        Repeater {
            model: group.items
            Item {
                required property string modelData
                width: modelData.startsWith("text:") ? txt.implicitWidth : 14; height: 14
                Icon { visible: !parent.modelData.startsWith("text:"); anchors.centerIn: parent; text: parent.modelData; size: 14; color: Theme.text }
                Label { id: txt; visible: parent.modelData.startsWith("text:"); anchors.centerIn: parent; text: parent.modelData.slice(5); font.pixelSize: 11; font.family: Theme.fontMono }
            }
        }
    }
}
