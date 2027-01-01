// The bell: opens the notifications, and only those (quick settings come out of the right side of the screen). Beside it stands
// how many are unread; a vertical bar has room for a dot only. Crossed out in Do Not Disturb. Scroll on it for the volume.
import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.services

BarButton {
    id: button
    readonly property int unread: Unread.count
    readonly property bool open: Notifs.panelOpen && !Notifs.quickOpen
    onClicked: Notifs.toggleList()
    Accessible.role: Accessible.Button
    Accessible.name: "Notifications" + (unread > 0 ? ", " + unread + " unread" : "") + (Notifs.dnd ? ", do not disturb is on" : "")
    Accessible.onPressAction: clicked()
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const audio = Pipewire.defaultAudioSink?.audio;
            if (audio) audio.volume = Math.max(0, Math.min(1, audio.volume + event.angleDelta.y / 120 * 0.05));
        }
    }
    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: Notifs.dnd ? "notifications_off" : "notifications"
        color: button.open ? Theme.barMark : button.unread > 0 && !Notifs.dnd ? Theme.barText : Theme.barDim
        Rectangle { visible: Theme.barVertical && button.unread > 0 && !Notifs.dnd; x: 12; y: 1; width: 6; height: 6; radius: 3; color: Theme.barMark }
    }
    Label {
        visible: !Theme.barVertical && button.unread > 0
        anchors.verticalCenter: parent.verticalCenter
        text: button.unread; font.weight: Font.DemiBold; color: Notifs.dnd ? Theme.barDim : Theme.barText
    }
}
