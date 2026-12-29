// A hexagon on/off button for the lock screen's quick toggles: filled with the accent colour when on.
import QtQuick
import qs.components
import qs.services

Hex {
    id: btn
    property string icon
    property bool active: false
    property bool preview: false
    signal clicked()
    size: 68
    fill: active ? Theme.accent : hit.containsMouse ? Theme.surfaceTop : Theme.surfaceHigh
    Behavior on fill { ColorAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
    Icon { anchors.centerIn: parent; text: btn.icon; size: 26; color: btn.active ? Theme.textOnAccent : Theme.text }
    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; enabled: !btn.preview; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
}
