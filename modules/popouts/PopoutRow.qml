// One clickable line in a popout: an icon, a text, and a tick when it is the chosen one.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: row
    property string icon
    property string text
    property bool checked: false
    signal clicked()

    width: parent?.width ?? 240
    height: 36
    radius: Theme.radius(10)
    color: Qt.alpha(Theme.text, hover.hovered ? 0.08 : 0)
    Behavior on color { ColorAnimation { duration: Theme.dur(100) } }

    Icon { id: glyph; x: 10; anchors.verticalCenter: parent.verticalCenter; text: row.icon; size: 20; color: row.checked ? Theme.accent : Theme.textDim }
    Label { x: 42; width: parent.width - 42 - 34; anchors.verticalCenter: parent.verticalCenter; text: row.text; elide: Text.ElideRight
            color: row.checked ? Theme.accent : Theme.text }
    Icon { visible: row.checked; anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } text: "check"; size: 18; color: Theme.accent }
    HoverHandler { id: hover }
    TapHandler { onTapped: row.clicked() }
}
