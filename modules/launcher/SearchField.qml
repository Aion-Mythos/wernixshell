// The top row of the launcher: search icon, text field, and the grid/list switch.
import QtQuick
import qs.components
import qs.services

Item {
    id: bar
    property alias text: input.text
    property string view: "grid"        // "grid" | "list"
    property bool showViewSwitch: true  // hidden for the > mode, which are always lists
    signal viewPicked(string view)
    signal keyPressed(var event)        // the panel decides what arrows, Tab and shortcuts do
    signal accepted()

    height: 56
    function focusInput() { input.forceActiveFocus(); }

    Row {
        anchors { left: parent.left; leftMargin: 18; verticalCenter: parent.verticalCenter }
        spacing: 12
        WernixMark { anchors.verticalCenter: parent.verticalCenter; size: 24; ring: Theme.textDim }      // the Wernix mark stands in for the search icon
        TextInput {
            id: input
            width: bar.width - 150
            anchors.verticalCenter: parent.verticalCenter
            focus: true
            color: Theme.text
            selectionColor: Theme.accent
            font.family: Theme.font
            font.pixelSize: 17
            clip: true
            Text {   // placeholder
                visible: !input.text
                text: "Search apps…   > actions"
                color: Theme.textDim; font: input.font
            }
            Keys.onPressed: e => bar.keyPressed(e)
            onAccepted: bar.accepted()      // Enter
        }
    }

    // Grid / list switch, saved in settings by the panel.
    Row {
        visible: bar.showViewSwitch
        anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
        spacing: 4
        Repeater {
            model: [{ id: "grid", icon: "grid_view" }, { id: "list", icon: "view_list" }]
            Rectangle {
                required property var modelData
                width: 32; height: 32; radius: Theme.radius(8)
                color: modelData.id === bar.view ? Theme.surfaceHigh : "transparent"
                Icon { anchors.centerIn: parent; text: modelData.icon; size: 20; color: modelData.id === bar.view ? Theme.accent : Theme.textDim }
                MouseArea { anchors.fill: parent; onClicked: bar.viewPicked(modelData.id) }
            }
        }
    }
}
