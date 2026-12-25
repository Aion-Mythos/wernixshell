// One local server: its port and program. Click, or Tab to it and press Enter, to open it in the browser.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: row
    required property var modelData
    function open() { Qt.openUrlExternally("http://localhost:" + modelData.port); TodayState.open = false; }
    readonly property color dim: activeFocus ? Theme.textOnAccent : Theme.textDim
    height: 32
    radius: Theme.radius(8)
    color: activeFocus ? Theme.accent : hover.hovered ? Theme.surfaceTop : Theme.surfaceHigh
    activeFocusOnTab: true
    Keys.onReturnPressed: open()
    Keys.onEnterPressed: open()
    HoverHandler { id: hover }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: row.open() }
    Label { id: port; x: 8; width: 52; anchors.verticalCenter: parent.verticalCenter; text: row.modelData.port; font.weight: Font.DemiBold; color: row.activeFocus ? Theme.textOnAccent : Theme.text }
    Label { anchors { left: port.right; right: go.left; rightMargin: 8; verticalCenter: parent.verticalCenter } elide: Text.ElideRight; text: row.modelData.name; textFormat: Text.PlainText; color: row.dim }
    Icon { id: go; anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: "open_in_new"; size: 15; color: row.dim }
}
