// Battery from UPower. Hidden on machines without a battery.
import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.services

Pill {
    id: pill
    onClicked: PopoutState.toggle("battery", pill)
    readonly property var dev: UPower.displayDevice
    readonly property real pct: dev?.percentage ?? 0     // 0..1
    readonly property bool charging: dev?.state === UPowerDeviceState.Charging
    visible: dev?.isPresent ?? false
    property bool compact: false          // blob only (the vertical bar)
    implicitHeight: 24

    BatteryBlob {
        anchors.verticalCenter: parent.verticalCenter
        width: 19; height: 19
        value: pct; charging: charging
        colour: pct < 0.15 && !charging ? Theme.error : Theme.accent
    }
    Label { visible: !compact; text: Math.round(pct * 100) + "%"; font.family: Theme.fontMono; font.pixelSize: 12; anchors.verticalCenter: parent.verticalCenter }
}
