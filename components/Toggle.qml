// On/off switch: a flat cut track with a hexagon knob, solid accent when on. Set `checked`; listen to `toggled(bool)`.
import QtQuick
import qs.services

Item {
    id: sw
    property bool checked: false
    signal toggled(bool value)
    implicitWidth: 48; implicitHeight: 24

    CutShape {
        anchors.fill: parent
        topLeft: 7; bottomRight: 7
        fill: sw.checked ? Theme.accent : Theme.surfaceTop
        Behavior on fill { ColorAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
    }
    Hex {
        size: 20; anchors.verticalCenter: parent.verticalCenter
        x: sw.checked ? parent.width - width - 4 : 4
        fill: sw.checked ? Theme.textOnAccent : Theme.textDim
        Behavior on x { NumberAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
    }
    MouseArea { anchors.fill: parent; onClicked: sw.toggled(!sw.checked) }
}
