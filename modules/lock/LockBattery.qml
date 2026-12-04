// Battery card: the charge as a filling blob and a percentage. Hidden on machines without a battery
// (the Settings preview shows a made-up 78%).
import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services

LockTile {
    id: card
    property bool preview: false
    readonly property var dev: UPower.displayDevice
    readonly property real pct: preview ? 0.78 : dev?.percentage ?? 0              // 0..1
    readonly property bool charging: !preview && dev?.state === UPowerDeviceState.Charging
    visible: Settings.lock.widgetBattery && (preview || (dev?.isPresent ?? false))
    width: 200; height: 120; radius: 30; tintAmount: 0.14

    BatteryBlob { id: blob; x: 24; anchors.verticalCenter: parent.verticalCenter; width: 44; height: 44
                  value: card.pct; charging: card.charging; colour: card.pct < 0.15 && !card.charging ? Theme.error : Theme.accent }
    Column {
        anchors { left: blob.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
        Label { text: Math.round(card.pct * 100) + "%"; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 34 }
        Label { text: card.charging ? "Charging" : "Battery"; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 13 }
    }
}
