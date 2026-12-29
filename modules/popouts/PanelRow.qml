// One line of the control panel: an icon, on a slanted mark while it is on, a name and in words what it is doing. A click
// switches it. With `more` there is an arrow at the right, which folds open what belongs to it (so does a right click, or the
// right arrow key). What is put in it stands at the right.
import QtQuick
import qs.components
import qs.modules.dashboard
import qs.services

Item {
    id: row
    property string icon
    property string text
    property string words
    property url cover                       // a picture in the place of the icon
    property bool on: false
    property bool more: false
    property bool unfolded: false
    property bool pressable: true
    default property alias extra: side.data
    signal clicked()
    signal opened()
    width: parent?.width ?? 0; implicitHeight: 46

    activeFocusOnTab: pressable
    Accessible.role: Accessible.CheckBox
    Accessible.name: text + ", " + words
    Accessible.checked: on
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()
    Keys.onRightPressed: if (more) opened()

    Rectangle { anchors.fill: parent; radius: Theme.radius(8); color: Qt.alpha(Theme.text, press.pressed ? 0.12 : press.containsMouse || row.unfolded ? 0.06 : 0)
                border { width: row.activeFocus ? 2 : 0; color: Theme.text } }
    MouseArea {
        id: press
        anchors.fill: parent
        enabled: row.pressable; hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: e => { if (e.button === Qt.LeftButton) row.clicked(); else if (row.more) row.opened(); }
    }
    Blade { visible: row.on; x: 10; width: 34; height: 30; anchors.verticalCenter: parent.verticalCenter }
    CutCover { visible: row.cover.toString() !== ""; x: 7; width: 40; height: 40; cut: 10; anchors.verticalCenter: parent.verticalCenter; source: row.cover }
    Icon { visible: row.cover.toString() === ""; x: 10; width: 34; horizontalAlignment: Text.AlignHCenter; anchors.verticalCenter: parent.verticalCenter
           text: row.icon; size: 22; color: row.on ? Theme.textOnAccent : Theme.text }
    Column {
        anchors { left: parent.left; leftMargin: 60; right: side.left; rightMargin: 8; verticalCenter: parent.verticalCenter }
        Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: row.text; font.weight: Font.DemiBold }
        Label { width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: row.words; font.pixelSize: 12; color: Theme.textDim }
    }
    Row {
        id: side
        anchors { right: parent.right; rightMargin: 2; verticalCenter: parent.verticalCenter }
        spacing: 2
        Rectangle {
            id: arrow
            visible: row.more
            width: 40; height: 36; radius: Theme.radius(8)
            color: Qt.alpha(Theme.text, open.containsMouse ? 0.1 : 0)
            border { width: activeFocus ? 2 : 0; color: Theme.text }
            activeFocusOnTab: row.more
            Accessible.role: Accessible.Button
            Accessible.name: "More about " + row.text
            Keys.onReturnPressed: row.opened()
            Keys.onEnterPressed: row.opened()
            Keys.onSpacePressed: row.opened()
            Icon { anchors.centerIn: parent; text: "chevron_right"; size: 22; rotation: row.unfolded ? 90 : 0; Behavior on rotation { NumberAnimation { duration: Theme.dur(160); easing.type: Theme.ease } } }
            MouseArea { id: open; anchors.fill: parent; hoverEnabled: true; onClicked: row.opened() }
        }
    }
}
