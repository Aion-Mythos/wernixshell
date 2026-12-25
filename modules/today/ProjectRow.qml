// One git project: a hexagon with how many things are left to do there (empty when none), name and branch, what is left in
// words, and buttons for a terminal and its folder. A click on the row opens the terminal.
import QtQuick
import qs.components
import qs.services
import "../../utils/Work.js" as Read

Rectangle {
    id: row
    required property var modelData
    required property int index
    property bool selected: false
    signal terminal()
    signal folder()
    readonly property bool dirty: modelData.changed > 0 || modelData.ahead > 0
    readonly property bool active: selected || hover.hovered
    readonly property color ink: selected ? Theme.textOnAccent : Theme.text
    readonly property color dim: selected ? Theme.textOnAccent : Theme.textDim
    readonly property int todo: modelData.changed + modelData.ahead
    height: 56
    radius: Theme.radius(8)
    color: selected ? Theme.accent : hover.hovered ? Theme.surface : "transparent"
    HoverHandler { id: hover }
    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: row.terminal() }

    Hex {
        id: count
        x: 12; anchors.verticalCenter: parent.verticalCenter; size: 32
        fill: !row.dirty ? "transparent" : row.selected ? Theme.textOnAccent : Theme.surfaceTop
        line: row.dirty ? "transparent" : row.selected ? Theme.textOnAccent : Theme.outline; lineWidth: 2
        Label { visible: row.dirty; anchors.centerIn: parent; text: row.todo > 99 ? "99+" : row.todo; font.pixelSize: row.todo > 99 ? 11 : 13; font.weight: Font.DemiBold
                color: row.selected ? Theme.accent : Theme.text }
    }
    Column {
        anchors { left: count.right; leftMargin: 14; right: state.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; elide: Text.ElideRight; text: row.modelData.name; textFormat: Text.PlainText; font.weight: row.dirty ? Font.DemiBold : Font.Normal; font.pixelSize: 15; color: row.ink }
        Label { width: parent.width; elide: Text.ElideRight; text: row.modelData.branch; textFormat: Text.PlainText; font.pixelSize: 12; color: row.dim }
    }
    Label { id: state; anchors { right: row.active ? buttons.left : parent.right; rightMargin: 12; verticalCenter: parent.verticalCenter }
            text: Read.status(row.modelData); color: row.dirty ? row.ink : row.dim }
    Row {
        id: buttons
        visible: row.active
        anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
        spacing: 4
        Pill {
            color: Qt.alpha(row.ink, 0.14); implicitHeight: 32; ink: row.ink
            Icon { text: "terminal"; size: 16; color: row.ink; anchors.verticalCenter: parent.verticalCenter }
            Label { text: "Terminal"; color: row.ink; anchors.verticalCenter: parent.verticalCenter }
            onClicked: row.terminal()
        }
        Pill {
            color: Qt.alpha(row.ink, 0.14); implicitHeight: 32; ink: row.ink
            Icon { text: "folder_open"; size: 16; color: row.ink; anchors.verticalCenter: parent.verticalCenter }
            Label { text: "Folder"; color: row.ink; anchors.verticalCenter: parent.verticalCenter }
            onClicked: row.folder()
        }
    }
}
