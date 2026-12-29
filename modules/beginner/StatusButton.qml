// Network and volume on the taskbar. A click opens quick settings, the wheel changes the volume.
import QtQuick
import Quickshell.Networking
import Quickshell.Services.Pipewire
import qs.components
import qs.modules.bar
import qs.services

BarButton {
    id: button
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var online: Networking.devices.values.find(d => d.connected) ?? null
    PwObjectTracker { objects: [button.sink] }
    onClicked: Notifs.panelOpen = !Notifs.panelOpen
    Accessible.role: Accessible.Button
    Accessible.name: "Quick settings"
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => {
            const audio = button.sink?.audio;
            if (audio) audio.volume = Math.max(0, Math.min(1, audio.volume + event.angleDelta.y / 120 * 0.05));
        }
    }
    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: !button.online ? "wifi_off" : button.online.type === DeviceType.Wifi ? "wifi" : "lan"; color: Theme.barText
    }
    Icon {
        anchors.verticalCenter: parent.verticalCenter
        text: button.sink?.audio?.muted ? "volume_off" : "volume_up"; color: Theme.barText
    }
}
