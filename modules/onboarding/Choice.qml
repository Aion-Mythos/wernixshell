// A selectable tile for the wizard: a flat block with two cut corners, framed in the accent colour when `selected`.
import QtQuick
import qs.components
import qs.services

Item {
    id: choice
    property bool selected: false
    property bool hovered: hover.hovered
    default property alias content: inner.data
    signal clicked()
    activeFocusOnTab: true
    Keys.onReturnPressed: choice.clicked()
    Keys.onSpacePressed: choice.clicked()

    Rectangle { anchors.fill: parent; color: Theme.surfaceHigh }
    Item { id: inner; anchors.fill: parent }
    Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.text, hover.hovered ? 0.08 : 0) }
    CutCorners {}
    CutShape {
        anchors.fill: parent; topRight: 18; bottomLeft: 18; fill: "transparent"
        visible: choice.selected || choice.activeFocus
        line: choice.selected ? Theme.accent : Theme.text; lineWidth: 4
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: choice.clicked() }
}
