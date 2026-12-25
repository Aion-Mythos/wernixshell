// Battery from UPower. Scroll on it for the brightness. Hidden on machines without a battery. The number shows while you point at it, while charging and
// when the battery is low (never in the vertical bar, which is too narrow).
import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.services

BarButton {
    id: button
    onClicked: PopoutState.toggle("battery", button)
    WheelHandler {
        enabled: Brightness.available
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: event => Brightness.set(Brightness.value + event.angleDelta.y / 120 * 0.05)
    }
    readonly property var dev: UPower.displayDevice
    readonly property real pct: dev?.percentage ?? 0     // 0..1
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging
    readonly property bool low: pct < 0.2 && !charging
    visible: dev?.isPresent ?? false

    HexGauge {
        anchors.verticalCenter: parent.verticalCenter
        size: 22; value: button.pct
        track: Theme.barTile; colour: button.low ? Theme.barError : Theme.barDim            // quiet while it is fine
        Icon { visible: button.charging; anchors.centerIn: parent; text: "bolt"; size: 13; color: Theme.barOnMark }
    }
    Label {
        visible: !Theme.barVertical && (button.hovered || button.charging || button.low)
        anchors.verticalCenter: parent.verticalCenter
        text: Math.round(button.pct * 100) + "%"; font.pixelSize: button.low ? 13 : 12; color: button.low ? Theme.barError : Theme.barText
    }
}
