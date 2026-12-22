// A round on/off button for the lock screen's quick toggles: an icon, filled with the accent colour when on.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: btn
    property string icon
    property bool active: false
    property bool preview: false
    signal clicked()
    width: 56; height: 56; radius: 28
    color: active ? Theme.accent : Qt.alpha(Theme.text, hit.containsMouse ? 0.18 : 0.10)
    border { width: 1; color: Qt.alpha(Theme.text, 0.12) }
    Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
    Icon { anchors.centerIn: parent; text: btn.icon; size: 26; color: btn.active ? Theme.textOnAccent : Theme.text }
    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; enabled: !btn.preview; cursorShape: Qt.PointingHandCursor; onClicked: btn.clicked() }
}
