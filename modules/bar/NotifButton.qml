// Bell: opens the history panel. Shows the count of saved notifications; bell is crossed out in Do Not Disturb.
import QtQuick
import qs.components
import qs.services

Pill {
    property bool compact: false          // icon only (the vertical bar)
    Icon { text: Notifs.dnd ? "notifications_off" : "notifications"; color: Notifs.dnd ? Theme.textDim : Theme.text }
    Label { visible: !compact && Notifs.history.length > 0; text: Notifs.history.length; font.family: Theme.fontMono; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
    onClicked: Notifs.panelOpen = !Notifs.panelOpen
}
