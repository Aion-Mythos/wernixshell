// The battery on the dashboard: how full it is, how long it lasts and how much power the computer takes from it. Not there on a
// computer without a battery.
import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.services
import "../../utils/Timers.js" as Format

Item {
    id: row
    readonly property var battery: UPower.displayDevice?.isLaptopBattery ? UPower.displayDevice : null
    readonly property real seconds: Pbd.timeLeft >= 0 ? Pbd.timeLeft : battery?.timeToEmpty ?? 0
    readonly property real charge: battery?.percentage ?? 0
    onChargeChanged: Pbd.refresh()
    visible: battery !== null
    height: visible ? 52 : 0
    Label { id: name; height: 28; text: "Battery"; font.pixelSize: 15; font.weight: Font.DemiBold }
    Label {
        anchors { left: name.right; leftMargin: 12; right: watts.left; rightMargin: 12; baseline: name.baseline }
        elide: Text.ElideRight; color: Theme.textDim
        text: !row.battery ? "" : Math.round(row.battery.percentage * 100) + "%, "
            + (UPower.onBattery ? (row.seconds >= 60 ? Format.length(Math.round(row.seconds / 60) * 60) + " left" : "in use") : row.battery.state === UPowerDeviceState.Charging ? "charging" : "plugged in")
    }
    Label { id: watts; visible: SystemStats.watts > 0; anchors.right: parent.right; height: 28; text: SystemStats.watts.toFixed(1) + " W"; font.family: Theme.fontTitle; font.pixelSize: 22 }
    Rectangle { y: 36; width: parent.width; height: 8; color: Theme.surfaceHigh
                Rectangle { readonly property real level: row.battery?.percentage ?? 0
                            width: parent.width * level; height: parent.height; color: level < 0.15 && UPower.onBattery ? Theme.error : Theme.textDim } }
}
