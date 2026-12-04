// A selectable tile for the wizard: a rounded card that is outlined in the accent colour when `selected`.
import QtQuick
import qs.services

Rectangle {
    id: choice
    property bool selected: false
    property bool hovered: hover.hovered
    default property alias content: inner.data
    signal clicked()
    radius: Theme.radius(14)
    color: Theme.surfaceHigh
    border { width: selected ? 2 : 1; color: selected ? Theme.accent : Qt.alpha(Theme.text, 0.12) }
    Behavior on border.color { ColorAnimation { duration: Theme.dur(120) } }
    Item { id: inner; anchors.fill: parent }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: Qt.alpha(Theme.text, hover.hovered ? 0.06 : 0) }
    HoverHandler { id: hover }
    TapHandler { onTapped: choice.clicked() }
}
