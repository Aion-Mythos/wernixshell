// On/off switch. Set `checked`; listen to `toggled(bool)`.
import QtQuick
import qs.services

Rectangle {
    id: sw
    property bool checked: false
    signal toggled(bool value)
    implicitWidth: 44; implicitHeight: 24; radius: 12
    color: checked ? Theme.accent : Theme.surfaceHigh
    Behavior on color { ColorAnimation { duration: 120 } }
    Rectangle {                                   // the sliding knob
        width: 18; height: 18; radius: 9; y: 3
        x: sw.checked ? parent.width - width - 3 : 3
        color: sw.checked ? Theme.textOnAccent : Theme.text
        Behavior on x { NumberAnimation { duration: 120 } }
    }
    MouseArea { anchors.fill: parent; onClicked: sw.toggled(!sw.checked) }
}
