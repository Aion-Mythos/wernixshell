// The "Undo" toast at the bottom of the Settings window: after you change something, a small bar names it and offers
// to take it back (Settings.undo). It goes away by itself after a few seconds. Changes made by the shell itself (a
// dragged widget, the automatic dark mode) are not offered.
import QtQuick
import qs.components
import qs.config
import qs.services

Rectangle {
    id: bar
    property var change: Settings.lastChange
    property bool shown: false
    readonly property string name: change ? SettingsState.labels[change.group + "." + change.keys[0]] ?? "" : ""
    readonly property bool whole: change ? change.keys.length > 4 : false

    onChangeChanged: if (change && SettingsState.open) { shown = true; hide.restart(); } else if (!change) shown = false
    Timer { id: hide; interval: 6500; onTriggered: bar.shown = false }

    width: row.implicitWidth + 28; height: 46; radius: Theme.radius(23)
    color: Theme.surfaceTop
    border { width: 1; color: Qt.alpha(Theme.text, 0.14) }
    opacity: shown ? 1 : 0; visible: opacity > 0.01
    y: shown ? 0 : 14
    Behavior on opacity { NumberAnimation { duration: Theme.dur(160) } }
    Behavior on y { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }

    Row {
        id: row
        anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 18 }
        spacing: 14
        Label { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13
                text: bar.whole ? "Look changed" : bar.name !== "" ? bar.name + " changed" : "Setting changed" }
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: undoLabel.implicitWidth + 24; height: 30; radius: 15
            color: Qt.alpha(Theme.accent, undoHover.hovered ? 1 : 0.85)
            Label { id: undoLabel; anchors.centerIn: parent; text: "Undo"; color: Theme.onAccent; font.pixelSize: 13; font.weight: Font.Medium }
            HoverHandler { id: undoHover }
            TapHandler { onTapped: { Settings.undo(); bar.shown = false; } }
        }
    }
}
