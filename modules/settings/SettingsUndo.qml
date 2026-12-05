// The Undo toast, styled like a GNOME AdwToast: a pill at the bottom centre of the window that names the change and
// offers to take it back (Settings.undo). It goes away by itself after a few seconds, or with its close button. Changes
// made by the shell itself (a dragged widget, the automatic dark mode) are not offered.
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

    width: row.implicitWidth + 24; height: 44; radius: 22
    color: Theme.surfaceTop
    border { width: 1; color: Theme.outline }
    opacity: shown ? 1 : 0; visible: opacity > 0.01
    y: shown ? 0 : 14
    Behavior on opacity { NumberAnimation { duration: Theme.dur(160) } }
    Behavior on y { NumberAnimation { duration: Theme.dur(200); easing.type: Easing.OutCubic } }

    Row {
        id: row
        anchors { verticalCenter: parent.verticalCenter; left: parent.left; leftMargin: 18 }
        spacing: 10
        Label { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 13
                text: bar.whole ? "Look changed" : bar.name !== "" ? bar.name + " changed" : "Setting changed" }
        Rectangle {      // the Undo button: flat, bold, accent text
            id: undo
            anchors.verticalCenter: parent.verticalCenter
            width: undoLabel.implicitWidth + 20; height: 30; radius: 15
            color: Qt.alpha(Theme.text, undoTap.pressed ? 0.14 : undoHover.hovered ? 0.08 : 0)
            activeFocusOnTab: true
            Keys.onReturnPressed: { Settings.undo(); bar.shown = false; }
            Keys.onSpacePressed: { Settings.undo(); bar.shown = false; }
            Label { id: undoLabel; anchors.centerIn: parent; text: "Undo"; color: Theme.accent; font.pixelSize: 13; font.weight: Font.Bold }
            FocusRing { active: undo.activeFocus; inset: 0; radius: 15 }
            HoverHandler { id: undoHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { id: undoTap; onTapped: { Settings.undo(); bar.shown = false; } }
        }
        Rectangle {      // dismiss
            anchors.verticalCenter: parent.verticalCenter
            width: 28; height: 28; radius: 14
            color: Qt.alpha(Theme.text, closeHover.hovered ? 0.08 : 0)
            Icon { anchors.centerIn: parent; text: "close"; size: 16; color: Theme.textDim }
            HoverHandler { id: closeHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: bar.shown = false }
        }
    }
}
