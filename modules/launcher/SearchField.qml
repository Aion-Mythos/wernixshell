// The top of the launcher: the text you type, very large, over a thick accent line, and in "All apps" the grid/list switch.
import QtQuick
import qs.components
import qs.services

Item {
    id: bar
    property alias text: input.text
    property alias atEnd: input.atEnd
    property string placeholder: "Search, or > for actions"
    property string view: "grid"        // "grid" | "list"
    property bool showViewSwitch: false
    signal viewPicked(string view)
    signal keyPressed(var event)        // the panel decides what arrows, Enter, Tab and shortcuts do
    signal keyReleased(var event)
    readonly property bool typing: input.activeFocus

    height: 68
    function focusInput() { input.forceActiveFocus(); }

    TextInput {
        id: input
        readonly property bool atEnd: cursorPosition === text.length
        anchors { left: parent.left; right: parent.right; rightMargin: bar.showViewSwitch ? 90 : 0; top: parent.top; bottom: line.top }
        verticalAlignment: TextInput.AlignVCenter
        focus: true
        color: Theme.text
        selectionColor: Theme.accent; selectedTextColor: Theme.textOnAccent
        font.family: Theme.fontTitle
        font.pixelSize: 28
        clip: true
        Text {   // placeholder
            visible: !input.text
            anchors.verticalCenter: parent.verticalCenter
            text: bar.placeholder
            color: Theme.textDim; font: input.font
        }
        Keys.onPressed: e => bar.keyPressed(e)
        Keys.onReleased: e => bar.keyReleased(e)
    }
    Rectangle { id: line; anchors.bottom: parent.bottom; width: parent.width; height: 4; color: Theme.accent }

    Row {
        visible: bar.showViewSwitch
        anchors { right: parent.right; verticalCenter: input.verticalCenter }
        spacing: 4
        Repeater {
            model: [{ id: "grid", icon: "grid_view" }, { id: "list", icon: "view_list" }]
            Rectangle {
                required property var modelData
                width: 40; height: 36; radius: Theme.radius(8)
                color: modelData.id === bar.view ? Theme.surfaceHigh : "transparent"
                Icon { anchors.centerIn: parent; text: parent.modelData.icon; size: 20; color: parent.modelData.id === bar.view ? Theme.text : Theme.textDim }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: bar.viewPicked(parent.modelData.id) }
            }
        }
    }
}
