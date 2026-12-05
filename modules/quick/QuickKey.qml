// A small key cap for the hints at the bottom of Quick: a word ("Ctrl") or a Material icon.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: key
    property string text
    property string icon
    implicitHeight: 20
    implicitWidth: Math.max(22, content.implicitWidth + 12)
    radius: Theme.radius(5)
    color: Qt.alpha(Theme.text, 0.07)
    border { width: 1; color: Theme.outline }

    Row {
        id: content
        anchors.centerIn: parent
        Icon { visible: key.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: key.icon; size: 14; color: Theme.textDim }
        Label { visible: key.text !== ""; anchors.verticalCenter: parent.verticalCenter; text: key.text; font.pixelSize: 11; color: Theme.textDim }
    }
}
