// Bell: opens the history panel. A dot means there are saved notifications; the bell is crossed out in Do Not Disturb.
import QtQuick
import qs.components
import qs.services

BarButton {
    Icon {
        text: Notifs.dnd ? "notifications_off" : "notifications"; color: Notifs.dnd ? Theme.textDim : Theme.text
        Rectangle { visible: !Notifs.dnd && Notifs.history.length > 0; x: 12; y: 1; width: 6; height: 6; radius: 3; color: Theme.accent }
    }
    onClicked: Notifs.panelOpen = !Notifs.panelOpen
}
