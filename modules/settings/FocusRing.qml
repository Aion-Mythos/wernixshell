// The keyboard focus ring: a 2 px accent outline drawn inside its parent while `active` is true (bind it to the
// parent's activeFocus). Mouse clicks never take focus in the Settings window, so the ring only shows for Tab and arrows.
import QtQuick
import qs.services

Rectangle {
    property bool active: false
    property int inset: 1
    visible: active
    anchors { fill: parent; margins: inset }
    color: "transparent"
    border { width: 2; color: Theme.accent }
}
