// The on/off switch drawn in a row. It only draws: the whole row is the click target (ToggleRow). Off is a neutral
// track with a visible outline, on is the accent.
import QtQuick
import qs.services

Rectangle {
    id: sw
    property bool checked: false
    implicitWidth: 46; implicitHeight: 26; radius: 13
    color: checked ? Theme.accent : Theme.surfaceHigh
    border { width: 1; color: checked ? Theme.accent : Theme.c("outline") }
    Behavior on color { ColorAnimation { duration: Theme.dur(140) } }
    Behavior on border.color { ColorAnimation { duration: Theme.dur(140) } }
    Rectangle {                                   // the knob
        width: sw.checked ? 20 : 16; height: width; radius: width / 2
        anchors.verticalCenter: parent.verticalCenter
        x: sw.checked ? parent.width - width - 3 : 4 + (20 - width) / 2
        color: sw.checked ? Theme.textOnAccent : Theme.textDim
        Behavior on x { NumberAnimation { duration: Theme.dur(140); easing.type: Easing.OutCubic } }
        Behavior on width { NumberAnimation { duration: Theme.dur(140) } }
        Behavior on color { ColorAnimation { duration: Theme.dur(140) } }
    }
}
