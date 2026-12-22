// Battery from UPower. Hidden on machines without a battery. The number shows while you point at it, while charging and
// when the battery is low (never in the vertical bar, which is too narrow).
import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.services

BarButton {
    id: button
    onClicked: PopoutState.toggle("battery", button)
    readonly property var dev: UPower.displayDevice
    readonly property real pct: dev?.percentage ?? 0     // 0..1
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging
    visible: dev?.isPresent ?? false

    BatteryBlob {
        anchors.verticalCenter: parent.verticalCenter
        width: 18; height: 18
        value: button.pct; charging: button.charging
        colour: button.pct < 0.15 && !button.charging ? Theme.error : Theme.accent
    }
    Label {
        visible: !Theme.barVertical && (button.hovered || button.charging || button.pct < 0.2)
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(button.pct * 100) + "%"; font.family: Theme.fontMono; font.pixelSize: 12
    }
}
