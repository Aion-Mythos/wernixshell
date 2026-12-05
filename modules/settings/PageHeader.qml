// The header bar of a page: no heavy chrome, just a back arrow (on sub-pages), the title and, on a sub-page, the name
// of the page it belongs to in small dim text above the title (the breadcrumb). Put it at the top of a content column.
import QtQuick
import qs.components
import qs.services

Item {
    id: bar
    property string title
    property string crumb                 // the parent page's name; shows the back arrow when set
    property string subtitle              // a dim line under the title (search results use it)
    signal back()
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
    Column {
        x: backButton.visible ? 46 : 0
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width - x
        spacing: 1
        Label { visible: bar.crumb !== ""; width: parent.width; text: bar.crumb; elide: Text.ElideRight; color: Theme.textDim; font.pixelSize: 12 }
        Label { width: parent.width; text: bar.title; elide: Text.ElideRight; font.pixelSize: bar.crumb !== "" ? 20 : 24; font.weight: Font.DemiBold }
        Label { visible: bar.subtitle !== ""; width: parent.width; text: bar.subtitle; elide: Text.ElideRight; color: Theme.textDim; font.pixelSize: 13 }
    }
}
