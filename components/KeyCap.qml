// One key as a small block with cut corners: a word ("Ctrl") or a Material icon.
import QtQuick
import qs.services

CutShape {
    id: key
    property string text
    property string icon
    implicitHeight: 26
    implicitWidth: Math.max(28, content.implicitWidth + 16)
    topRight: 8; bottomLeft: 8
    fill: Theme.surfaceHigh

    Row {
        id: content
        anchors.centerIn: parent
        Icon { visible: key.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: key.icon; size: 15; color: Theme.text }
        Label { visible: key.text !== ""; anchors.verticalCenter: parent.verticalCenter; text: key.text; color: Theme.text }
    }
}
