// The mark of a VPN: a key, in the bar and on the taskbar only while one is on. A click opens quick settings.
import QtQuick
import qs.components
import qs.services

BarButton {
    id: button
    visible: Vpn.on
    onClicked: Notifs.panelOpen = !Notifs.panelOpen
    Accessible.role: Accessible.Button
    Accessible.name: "VPN: " + Vpn.words + ". Opens quick settings"
    Accessible.onPressAction: clicked()
    Icon { anchors.verticalCenter: parent.verticalCenter; text: "key"; color: Theme.beginner ? Theme.barText : Theme.barDim }
}
