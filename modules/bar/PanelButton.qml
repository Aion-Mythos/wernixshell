// Opens the control panel (scroll on it for the volume): the switches and the notifications. Before its icon stands how many notifications are
// unread, or a crossed-out bell in Do Not Disturb. A vertical bar has room for one icon: the bell, with a dot, or that.
import QtQuick
import Quickshell.Services.Pipewire
import qs.components
import qs.services

BarButton {
    id: button
    readonly property int unread: Unread.count
    readonly property bool bell: unread > 0 || Notifs.dnd
    onClicked: Notifs.panelOpen = !Notifs.panelOpen
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const audio = Pipewire.defaultAudioSink?.audio;
            if (audio) audio.volume = Math.max(0, Math.min(1, audio.volume + event.angleDelta.y / 120 * 0.05));
        }
    }
    Icon {
        visible: button.bell
        anchors.verticalCenter: parent.verticalCenter
        text: Notifs.dnd ? "notifications_off" : "notifications"
        color: Theme.barVertical && Notifs.panelOpen ? Theme.barMark : Notifs.dnd ? Theme.barDim : Theme.barText
        Rectangle { visible: Theme.barVertical && !Notifs.dnd; x: 12; y: 1; width: 6; height: 6; radius: 3; color: Theme.barMark }
    }
    Label {
        visible: !Theme.barVertical && button.unread > 0
        anchors.verticalCenter: parent.verticalCenter
        text: button.unread; font.weight: Font.DemiBold; color: Notifs.dnd ? Theme.barDim : Theme.barText
    }
    Icon {
        visible: !Theme.barVertical || !button.bell
        anchors.verticalCenter: parent.verticalCenter
        text: "tune"; color: Notifs.panelOpen ? Theme.barMark : Theme.barDim
    }
}
