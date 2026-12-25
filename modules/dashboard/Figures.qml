// How the computer is doing, in four large figures.
import QtQuick
import Quickshell.Services.UPower
import qs.components
import qs.services

Row {
    id: figures
    signal pressed()
    readonly property real battery: UPower.displayDevice?.isLaptopBattery ? UPower.displayDevice.percentage : -1
    spacing: 72
    opacity: over.hovered ? 0.8 : 1
    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: figures.pressed() }
    Repeater {
        model: [{ name: "Processor", value: Math.round(SystemStats.cpu * 100) + "%", high: SystemStats.cpu > 0.9, there: true },
                { name: "Memory", value: Math.round(SystemStats.memory * 100) + "%", high: SystemStats.memory > 0.9, there: true },
                { name: "Temperature", value: Math.round(SystemStats.cpuTemp) + "°", high: SystemStats.cpuTemp > 90, there: SystemStats.cpuTemp > 0 },
                { name: "Battery", value: Math.round(figures.battery * 100) + "%", high: figures.battery < 0.15 && UPower.onBattery, there: figures.battery >= 0 }]
        Column {
            required property var modelData
            visible: modelData.there
            Label { height: 48; text: parent.modelData.value; font.family: Theme.fontTitle; font.pixelSize: 44; color: parent.modelData.high ? Theme.error : Theme.text }
            Label { height: 28; text: parent.modelData.name; font.pixelSize: 18; color: Theme.textDim }
        }
    }
}
