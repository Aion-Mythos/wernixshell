// Wizard step 5: bar position and style, with a small picture of the result.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.services

Item {
    readonly property var styles: [{ value: "islands", label: "Islands" }, { value: "pill", label: "Pill" }, { value: "glass", label: "Glass" }, { value: "floating", label: "Floating" },
                                   { value: "outline", label: "Outline" }, { value: "neon", label: "Neon" }, { value: "tabs", label: "Tabs" }, { value: "notch", label: "Notch" },
                                   { value: "straight", label: "Straight" }, { value: "dock", label: "Dock" }, { value: "line", label: "Line" }, { value: "transparent", label: "Transparent" }]
    BarPreview { id: pic; anchors { top: parent.top; horizontalCenter: parent.horizontalCenter } width: 400; height: 225 }
    Segmented {
        id: where
        anchors { top: pic.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
        options: [{ value: "top", label: "Top" }, { value: "bottom", label: "Bottom" }, { value: "left", label: "Left" }, { value: "right", label: "Right" }]
        current: Settings.bar.position
        onPicked: v => Settings.set("bar", "position", v)
    }
    Flow {
        anchors { top: where.bottom; topMargin: 14; horizontalCenter: parent.horizontalCenter }
        width: parent.width - 60; spacing: 8
        Repeater {
            model: parent.parent.styles
            Rectangle {
                required property var modelData
                readonly property bool on: Settings.bar.style === modelData.value
                width: lbl.implicitWidth + 28; height: 32; radius: 16
                color: on ? Theme.accent : Theme.surfaceHigh
                Label { id: lbl; anchors.centerIn: parent; text: modelData.label; font.pixelSize: 13; color: parent.on ? Theme.textOnAccent : Theme.text }
                TapHandler { onTapped: Settings.set("bar", "style", modelData.value) }
            }
        }
    }
}
