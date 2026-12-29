// One page in the rail: an icon and the page name. The selected one is an inverted block that runs into the page next
// to it. Tab focuses it, Enter opens it.
import QtQuick
import qs.components
import qs.services

Item {
    id: item
    required property var page                // an entry of SettingsIndex.pages
    required property int index
    property bool current: false
    signal clicked()

    readonly property color ink: current ? Theme.text : Theme.textOnAccent
    height: 36
    activeFocusOnTab: true
    Keys.onReturnPressed: item.clicked()
    Keys.onSpacePressed: item.clicked()

    CutShape {
        anchors.fill: parent; topLeft: 12; bottomLeft: 12; line: "transparent"       // one piece with the page
        fill: item.current ? Theme.panel : Qt.alpha(Theme.textOnAccent, tap.pressed ? 0.24 : hover.hovered ? 0.14 : 0)
    }
    Icon { x: 14; anchors.verticalCenter: parent.verticalCenter; text: item.page.icon; size: 20; color: item.ink }
    Label { x: 46; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 46 - 10
            text: item.page.name; elide: Text.ElideRight; font.weight: item.current ? Font.Bold : Font.Medium; color: item.ink }
    Rectangle { visible: item.activeFocus; anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 14; rightMargin: 14 } height: 2; color: item.ink }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: item.clicked() }
}
