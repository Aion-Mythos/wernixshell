// The top of a page: the title in large letters, with a back button before it on sub-pages. `actions` is a slot at the
// right end for small controls (Theme Center keeps its tint sun there).
import QtQuick
import qs.components
import qs.services

Item {
    id: bar
    property string title
    property string crumb                 // the parent page's name; when set this is a sub-page and gets the back button
    property string subtitle              // a dim line under the title (search results use it)
    signal back()
    property alias actions: actionBox.data
    height: 96

    Item {
        id: backButton
        visible: bar.crumb !== ""
        width: 36; height: 36
        anchors.verticalCenter: parent.verticalCenter
        activeFocusOnTab: true
        Keys.onReturnPressed: bar.back()
        Keys.onSpacePressed: bar.back()
        CutShape { anchors.fill: parent; topLeft: 10; bottomLeft: 10; fill: hover.hovered || tap.pressed ? Theme.accent : Theme.surfaceTop }
        Icon { anchors.centerIn: parent; text: "arrow_back"; size: 22; color: hover.hovered || tap.pressed ? Theme.textOnAccent : Theme.text }
        FocusRing { active: backButton.activeFocus; inset: -3 }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: tap; onTapped: bar.back() }
    }
    Item {
        id: actionBox
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: childrenRect.width; height: childrenRect.height
    }
    Column {
        x: backButton.visible ? 52 : 16
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - actionBox.width
        spacing: 2
        Label { width: parent.width; text: bar.title; elide: Text.ElideRight; font.family: Theme.fontTitle; font.pixelSize: bar.crumb !== "" ? 28 : 44 }
        Label { visible: bar.subtitle !== ""; width: parent.width; text: bar.subtitle; elide: Text.ElideRight; color: Theme.textDim }
    }
}
