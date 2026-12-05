// One page in the sidebar: a monochrome line icon and the page name. Only the selected one is highlighted: a soft
// rounded pill in the "selected" surface with a small accent indicator, like GNOME 47. Tab focuses it, Enter opens it.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: item
    required property var page                // an entry of SettingsIndex.pages
    required property int index
    property bool current: false
    signal clicked()

    height: 36
    radius: Theme.radius(10)
    color: current ? Theme.secondaryContainer : Qt.alpha(Theme.text, tap.pressed ? 0.10 : hover.hovered ? 0.06 : 0)
    Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
    activeFocusOnTab: true
    Keys.onReturnPressed: item.clicked()
    Keys.onSpacePressed: item.clicked()

    Rectangle {      // the accent indicator
        x: 5; anchors.verticalCenter: parent.verticalCenter
        width: 3; height: item.current ? 18 : 0; radius: 1.5
        color: Theme.accent
        Behavior on height { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
    }
    Icon { x: 16; anchors.verticalCenter: parent.verticalCenter; text: item.page.icon; size: 20
           color: item.current ? Theme.text : Theme.textDim }
    Label { x: 48; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 48 - 10
            text: item.page.name; elide: Text.ElideRight; font.pixelSize: 14; font.weight: item.current ? Font.DemiBold : Font.Normal
            color: Theme.text }
    FocusRing { active: item.activeFocus; inset: 0; radius: item.radius }
    HoverHandler { id: hover }
    TapHandler { id: tap; onTapped: item.clicked() }
}
