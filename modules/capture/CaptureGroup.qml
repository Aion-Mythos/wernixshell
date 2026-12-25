// One part of the capture menu: a heading and its choices. `missing` says which packages to install when its
// program isn't there; the choices are then dimmed and can't be used.
import QtQuick
import qs.components
import qs.services

Column {
    id: group
    property string title
    property string missing
    property bool dimmed: Capture.busy
    default property alias content: choices.data
    width: parent.width
    spacing: 8

    Item {
        width: parent.width; height: heading.implicitHeight
        Label { id: heading; text: group.title; font.family: Theme.fontTitle; font.pixelSize: 18 }
        Label { anchors { right: parent.right; baseline: heading.baseline } text: group.missing; color: Theme.textDim }
    }
    Column {
        id: choices
        width: parent.width
        spacing: 8
        enabled: group.missing === ""
        opacity: !enabled || group.dimmed ? 0.4 : 1
    }
}
