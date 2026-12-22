// The top row of the launcher: the Wernix mark, the text field, and the grid/list switch (a small two-button track).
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

    WernixMark { id: mark; x: 20; anchors.verticalCenter: parent.verticalCenter; size: 22; ring: Theme.textDim }      // the Wernix mark stands in for the search icon
    TextInput {
        id: input
        anchors { left: mark.right; leftMargin: 14; right: switchTrack.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        focus: true
        color: Theme.text
        selectionColor: Theme.accent; selectedTextColor: Theme.textOnAccent
        font.family: Theme.font
        font.pixelSize: 18
        clip: true
        Text {   // placeholder
            visible: !input.text
            text: "Search apps…   > actions"
            color: Theme.textDim; font: input.font
        }
        Keys.onPressed: e => bar.keyPressed(e)
        onAccepted: bar.accepted()      // Enter
    }

    // Grid / list switch, saved in settings by the panel.
    Rectangle {
        id: switchTrack
        visible: bar.showViewSwitch
        anchors { right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
        width: 68; height: 32; radius: Theme.radius(10)
        color: Qt.alpha(Theme.text, 0.07)
        Rectangle {      // the thumb under the picked button
            width: 30; height: 26; radius: Theme.radius(8); y: 3
            x: bar.view === "grid" ? 3 : 35
            color: Qt.alpha(Theme.text, 0.14)
            Behavior on x { NumberAnimation { duration: Theme.dur(140); easing.type: Easing.OutCubic } }
        }
        Repeater {
            model: [{ id: "grid", icon: "grid_view" }, { id: "list", icon: "view_list" }]
            Item {
                required property var modelData
                required property int index
                x: 2 + index * 32; width: 32; height: 32
                Icon { anchors.centerIn: parent; text: parent.modelData.icon; size: 18; color: parent.modelData.id === bar.view ? Theme.text : Theme.textDim }
                TapHandler { onTapped: bar.viewPicked(parent.modelData.id) }
            }
        }
    }
}
