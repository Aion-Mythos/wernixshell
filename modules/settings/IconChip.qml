// A round-ended button with an icon and a short label, for the actions at the top of a page.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: chip
    property string icon
    property string text
    property bool accent: false
    signal clicked()
    height: 40; width: row.width + 28; radius: height / 2
    color: accent ? Theme.accent : Qt.alpha(Theme.text, hover.hovered ? 0.14 : 0.08)
    Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Icon { anchors.verticalCenter: parent.verticalCenter; text: chip.icon; size: 20; color: chip.accent ? Theme.onAccent : Theme.accent }
        Label { anchors.verticalCenter: parent.verticalCenter; text: chip.text; color: chip.accent ? Theme.onAccent : Theme.text; font.pixelSize: 14 }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: chip.clicked() }
}
