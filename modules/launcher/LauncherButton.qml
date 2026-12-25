// A small button in the launcher: an icon, a word and, if there is one, the key that does the same. Without `text` it is
// an icon alone. `ink` is the colour of what it sits on top of.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: button
    property string icon
    property string text
    property string key
    property color ink: Theme.text
    signal clicked()

    implicitWidth: text === "" ? 36 : content.implicitWidth + 24
    implicitHeight: 36
    radius: Theme.radius(8)
    color: Qt.alpha(ink, hover.hovered ? 0.24 : 0.12)

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 8
        Icon { anchors.verticalCenter: parent.verticalCenter; text: button.icon; size: 18; color: button.ink }
        Label { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: button.text; color: button.ink }
        Label { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: button.key; color: Qt.alpha(button.ink, 0.7); font.pixelSize: 11 }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    MouseArea { anchors.fill: parent; onClicked: button.clicked() }
}
