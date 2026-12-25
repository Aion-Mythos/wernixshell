// Battery card: the charge as a filling hexagon and a percentage. Hidden on machines without a battery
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
    width: 210; height: 120

    HexGauge { id: blob; x: 24; anchors.verticalCenter: parent.verticalCenter; size: 60; track: Theme.surfaceTop; value: card.pct; colour: card.pct < 0.15 && !card.charging ? Theme.error : Theme.accent }
    Column {
        anchors { left: blob.right; leftMargin: 16; verticalCenter: parent.verticalCenter }
        Label { text: Math.round(card.pct * 100) + "%"; font.family: Theme.fontTitle; font.pixelSize: 36 }
        Label { text: card.charging ? "Charging" : "Battery"; color: Theme.textDim; font.family: Theme.fontSub; font.pixelSize: 13 }
    }
}
