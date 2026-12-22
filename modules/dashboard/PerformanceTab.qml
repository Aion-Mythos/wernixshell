// The Performance tab, as tiles: the processor, battery and uptime on top; memory, storage and network below.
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

    Tile {
        id: cpu
        x: 0; y: 0; width: 440; height: 220
        tone: Theme.c("primaryContainer"); ink: Theme.c("onPrimaryContainer")
        Label { text: SystemStats.cpuName; color: Qt.alpha(cpu.ink, 0.7); font.family: Theme.fontData; font.pixelSize: 12 }
        Row { y: 22; spacing: 16
            Label { text: Math.round(SystemStats.cpu * 100) + "%"; color: cpu.ink; font.family: Theme.fontWide; font.weight: Font.Medium; font.pixelSize: 64 }
            Column { anchors.bottom: parent.bottom; anchors.bottomMargin: 10
                Label { text: SystemStats.cpuTemp > 0 ? Math.round(SystemStats.cpuTemp) + "°C" : ""; color: cpu.ink; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 26 }
                Label { text: "processor"; color: Qt.alpha(cpu.ink, 0.7); font.family: Theme.fontScript; font.italic: true; font.pixelSize: 14 } } }
        CpuGraph { anchors.bottom: parent.bottom; width: parent.width; height: 56; values: SystemStats.cpuHistory }
    }
    Tile {
        id: battery
        x: 452; y: 0; width: 150; height: 220; visible: tab.bat?.isPresent ?? false
        tone: Theme.accent; ink: Theme.textOnAccent; glass: 0.95
        Column { anchors.centerIn: parent; spacing: 10
            BatteryBlob { width: 100; height: 100; anchors.horizontalCenter: parent.horizontalCenter; animated: true
                          value: tab.bat?.percentage ?? 0; charging: tab.bat?.state === UPowerDeviceState.Charging
                          colour: battery.ink; track: Qt.alpha(battery.ink, 0.22); boltColour: battery.tone }
            Column { anchors.horizontalCenter: parent.horizontalCenter
                Label { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round((tab.bat?.percentage ?? 0) * 100) + "%"; color: battery.ink; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 24 }
                Label { anchors.horizontalCenter: parent.horizontalCenter; color: battery.ink; font.family: Theme.fontScript; font.italic: true; font.pixelSize: 13
                        text: tab.bat?.state === UPowerDeviceState.Charging ? "charging" : tab.bat?.state === UPowerDeviceState.FullyCharged ? "full" : "on battery" } } }
    }
    Tile {
        x: 614; y: 0; width: 166; height: 220; glass: 0.7
        Column { anchors.centerIn: parent; spacing: 6
            Icon { anchors.horizontalCenter: parent.horizontalCenter; text: "schedule"; size: 34; color: Theme.accent3 }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: SystemStats.uptime; font.family: Theme.fontDisplay; font.weight: Font.Medium; font.pixelSize: 24 }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: "uptime"; font.family: Theme.fontScript; font.italic: true; color: Theme.textDim; font.pixelSize: 14 } }
    }
    Tile {
        id: mem
        x: 0; y: 232; width: 252; height: 248
        tone: Theme.c("secondaryContainer"); ink: Theme.c("onSecondaryContainer")
        Column { anchors.centerIn: parent; spacing: 8
            Ring { anchors.horizontalCenter: parent.horizontalCenter; width: 120; height: 120; thickness: 10; icon: "developer_board"; colour: Theme.accent3; track: Qt.alpha(mem.ink, 0.16)
                   value: SystemStats.memory; text: Math.round(SystemStats.memory * 100) + "%" }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Memory"; color: mem.ink; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 16 }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: SystemStats.memoryUsedGb.toFixed(1) + " of " + SystemStats.memoryTotalGb.toFixed(1) + " GB"; color: Qt.alpha(mem.ink, 0.75); font.family: Theme.fontMono; font.pixelSize: 12 } }
    }
    Tile {
        id: disk
        x: 264; y: 232; width: 252; height: 248
        tone: Theme.c("tertiaryContainer"); ink: Theme.c("onTertiaryContainer")
        Column { anchors.centerIn: parent; spacing: 8
            Ring { anchors.horizontalCenter: parent.horizontalCenter; width: 120; height: 120; thickness: 10; icon: "hard_drive"; colour: Theme.accent2; track: Qt.alpha(disk.ink, 0.16)
                   value: SystemStats.disk; text: Math.round(SystemStats.disk * 100) + "%" }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: "Storage"; color: disk.ink; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 16 }
            Label { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(SystemStats.diskUsedGb) + " of " + Math.round(SystemStats.diskTotalGb) + " GB"; color: Qt.alpha(disk.ink, 0.75); font.family: Theme.fontMono; font.pixelSize: 12 } }
    }
    Tile {
        x: 528; y: 232; width: 252; height: 248; glass: 0.7
        Column { width: parent.width; spacing: 6
            Row { spacing: 8; Icon { text: "swap_vert"; size: 20; color: Theme.accent }
                  Label { anchors.verticalCenter: parent.verticalCenter; text: "Network"; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 16 } }
            Sparkline { width: parent.width; height: 80; values: SystemStats.netHistory }
            Label { text: "↓ " + tab.rate(SystemStats.netDown); font.family: Theme.fontMono; color: Theme.accent; font.pixelSize: 15 }
            Label { text: "↑ " + tab.rate(SystemStats.netUp); font.family: Theme.fontMono; color: Theme.accent2; font.pixelSize: 15 }
            Label { text: tab.size(SystemStats.netTotalDown) + " down since boot"; font.family: Theme.fontMono; color: Theme.textDim; font.pixelSize: 11 } }
    }
}
