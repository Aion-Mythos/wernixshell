// The header bar of a page: no heavy chrome, just a back arrow (on sub-pages), the title and, on a sub-page, the name
// of the page it belongs to in small dim text above the title (the breadcrumb). Put it at the top of a content column.
// `actions` is a slot at the right end for small controls (Theme Center keeps its tint sun there).
import QtQuick
import qs.components
import qs.services

Item {
    id: bar
    property string title
    property string crumb                 // the parent page's name; shows the back arrow when set
    property string subtitle              // a dim line under the title (search results use it)
    signal back()
    property alias actions: actionBox.data
    height: 64

    Rectangle {
        id: backButton
        visible: bar.crumb !== ""
        width: 36; height: 36; radius: 18
        anchors.verticalCenter: parent.verticalCenter
        color: Qt.alpha(Theme.text, tap.pressed ? 0.14 : hover.hovered ? 0.08 : 0)
        Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
        activeFocusOnTab: true
        Keys.onReturnPressed: bar.back()
        Keys.onSpacePressed: bar.back()
        Icon { anchors.centerIn: parent; text: "arrow_back"; size: 22 }
        FocusRing { active: backButton.activeFocus; inset: 0; radius: 18 }
        HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
        TapHandler { id: tap; onTapped: bar.back() }
    }
    Item {
        id: actionBox
        anchors { right: parent.right; verticalCenter: parent.verticalCenter }
        width: childrenRect.width; height: childrenRect.height
    }
    Column {
        x: backButton.visible ? 46 : 0
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x - actionBox.width
        spacing: 1
        Label { visible: bar.crumb !== ""; width: parent.width; text: bar.crumb; elide: Text.ElideRight; color: Theme.textDim; font.pixelSize: 12 }
        Label { width: parent.width; text: bar.title; elide: Text.ElideRight; font.pixelSize: bar.crumb !== "" ? 20 : 24; font.weight: Font.DemiBold }
        Label { visible: bar.subtitle !== ""; width: parent.width; text: bar.subtitle; elide: Text.ElideRight; color: Theme.textDim; font.pixelSize: 13 }
    }
}
