// One page in the sidebar: a round icon badge, the page name and a one-line description. Items of the same group
// are joined (big corners at the start and end of the group); the selected one is fully rounded and coloured.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: item
    required property var page                // an entry of SettingsIndex.pages
    required property int index
    property bool current: false
    property bool groupStart: false
    property bool groupEnd: false
    signal clicked()

    readonly property int big: 22
    readonly property int small: 4
    readonly property int radiusTop: tap.pressed ? 10 : current ? 24 : groupStart ? big : small
    readonly property int radiusBottom: tap.pressed ? 10 : current ? 24 : groupEnd ? big : small

    height: 56
    color: current ? Theme.c("primaryContainer") : Qt.alpha(Theme.surface, 0.85 * Theme.opacity)
    border { width: 1; color: Qt.alpha(Theme.text, 0.10) }          // the glass rim
    topLeftRadius: radiusTop; topRightRadius: radiusTop
    bottomLeftRadius: radiusBottom; bottomRightRadius: radiusBottom
    Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
    Behavior on topLeftRadius { NumberAnimation { duration: Theme.dur(150); easing.type: Easing.OutCubic } }
    Behavior on topRightRadius { NumberAnimation { duration: Theme.dur(150); easing.type: Easing.OutCubic } }
    Behavior on bottomLeftRadius { NumberAnimation { duration: Theme.dur(150); easing.type: Easing.OutCubic } }
    Behavior on bottomRightRadius { NumberAnimation { duration: Theme.dur(150); easing.type: Easing.OutCubic } }

    Rectangle {   // hover / press wash
        anchors.fill: parent
        topLeftRadius: item.topLeftRadius; topRightRadius: item.topRightRadius
        bottomLeftRadius: item.bottomLeftRadius; bottomRightRadius: item.bottomRightRadius
        color: Qt.alpha(Theme.text, tap.pressed ? 0.12 : hover.hovered && !item.current ? 0.06 : 0)
        Behavior on color { ColorAnimation { duration: Theme.dur(100) } }
    }
    HoverHandler { id: hover }
    TapHandler { id: tap; onTapped: item.clicked() }

    Row {
        anchors { fill: parent; leftMargin: 12 }
        spacing: 12
        Rectangle {
            width: 38; height: 38; radius: 19
            anchors.verticalCenter: parent.verticalCenter
            color: item.current ? Theme.accent : Theme.secondaryContainer
            Behavior on color { ColorAnimation { duration: Theme.dur(150) } }
            Icon { anchors.centerIn: parent; text: item.page.icon; size: 22
                   color: item.current ? Theme.onAccent : Theme.c("onPrimaryContainer") }
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 40 - 12 - 12
            Label { text: item.page.name; width: parent.width; elide: Text.ElideRight; font.pixelSize: 14
                    color: item.current ? Theme.c("onPrimaryContainer") : Theme.text }
            Label { text: item.page.about; width: parent.width; elide: Text.ElideRight; font.pixelSize: 11
                    color: item.current ? Theme.c("onPrimaryContainer") : Theme.textDim }
        }
    }
}
