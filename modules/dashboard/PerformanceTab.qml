// The Performance tab: the processor across the top with the battery and uptime beside it, a thin line, then memory
// and storage as bars next to the network.
import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.services

Item {
    id: tab
    implicitWidth: 780; implicitHeight: 480
    readonly property bool bin: Settings.region.dataUnits !== "decimal"
    readonly property real k: bin ? 1024 : 1000
    // Sizes and speeds in the unit chosen in Settings > Language & region (binary: KiB, MiB; decimal: kB, MB).
    function size(b) {
        const units = bin ? ["B", "KiB", "MiB", "GiB", "TiB"] : ["B", "kB", "MB", "GB", "TB"];
        let i = 0; while (b >= k && i < units.length - 1) { b /= k; i++; }
        return (i > 1 ? b.toFixed(1) : Math.round(b)) + " " + units[i];
    }
    function rate(b) { return size(b) + "/s"; }
    readonly property var bat: UPower.displayDevice

    Item {
        x: 12; y: 0; width: 756; height: 226
        Label { text: SystemStats.cpuName; color: Theme.textDim; font.family: Theme.fontData; font.pixelSize: 12 }
        Row { y: 22; spacing: 16
            Label { text: Math.round(SystemStats.cpu * 100) + "%"; font.family: Theme.fontWide; font.weight: Font.Medium; font.pixelSize: 64 }
            Column { anchors.bottom: parent.bottom; anchors.bottomMargin: 10
                Label { text: SystemStats.cpuTemp > 0 ? Math.round(SystemStats.cpuTemp) + "°C" : ""; color: Theme.accent; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 26 }
                Label { text: "processor"; color: Theme.textDim; font.family: Theme.fontScript; font.italic: true; font.pixelSize: 14 } } }
        Row { anchors.right: parent.right; y: 14; height: 84; spacing: 36
            Row { anchors.verticalCenter: parent.verticalCenter; spacing: 14; visible: tab.bat?.isPresent ?? false
                BatteryBlob { width: 72; height: 72; anchors.verticalCenter: parent.verticalCenter; animated: true
                              value: tab.bat?.percentage ?? 0; charging: tab.bat?.state === UPowerDeviceState.Charging
                              colour: Theme.accent; track: Qt.alpha(Theme.text, 0.12); boltColour: Theme.textOnAccent }
                Column { anchors.verticalCenter: parent.verticalCenter
                    Label { text: Math.round((tab.bat?.percentage ?? 0) * 100) + "%"; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 24 }
                    Label { color: Theme.textDim; font.family: Theme.fontScript; font.italic: true; font.pixelSize: 14
                            text: tab.bat?.state === UPowerDeviceState.Charging ? "charging" : tab.bat?.state === UPowerDeviceState.FullyCharged ? "full" : "on battery" } } }
            Column { anchors.verticalCenter: parent.verticalCenter
                Label { text: SystemStats.uptime; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 24 }
                Label { text: "uptime"; color: Theme.textDim; font.family: Theme.fontScript; font.italic: true; font.pixelSize: 14 } }
        }
        CpuGraph { anchors.bottom: parent.bottom; width: parent.width; height: 96; values: SystemStats.cpuHistory }
    }
    Rectangle { y: 250; width: parent.width; height: 1; color: Theme.outline }
    Column {
        x: 12; y: 278; width: 352; spacing: 32
        StatBar { width: parent.width; icon: "developer_board"; name: "Memory"; value: SystemStats.memory; colour: Theme.accent2
                  detail: SystemStats.memoryUsedGb.toFixed(1) + " of " + SystemStats.memoryTotalGb.toFixed(1) + " GB" }
        StatBar { width: parent.width; icon: "hard_drive"; name: "Storage"; value: SystemStats.disk; colour: Theme.accent3
                  detail: Math.round(SystemStats.diskUsedGb) + " of " + Math.round(SystemStats.diskTotalGb) + " GB" }
    }
    Column {
        x: 416; y: 278; width: 352; spacing: 8
        Row { spacing: 8; Icon { text: "swap_vert"; size: 18; color: Theme.accent }
              Label { anchors.verticalCenter: parent.verticalCenter; text: "Network"; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 14 } }
        Sparkline { width: parent.width; height: 84; values: SystemStats.netHistory }
        Row { spacing: 24
            Label { text: "↓ " + tab.rate(SystemStats.netDown); font.family: Theme.fontMono; color: Theme.accent; font.pixelSize: 15 }
            Label { text: "↑ " + tab.rate(SystemStats.netUp); font.family: Theme.fontMono; color: Theme.accent2; font.pixelSize: 15 } }
        Label { text: tab.size(SystemStats.netTotalDown) + " down since boot"; font.family: Theme.fontMono; color: Theme.textDim; font.pixelSize: 12 }
    }
}
