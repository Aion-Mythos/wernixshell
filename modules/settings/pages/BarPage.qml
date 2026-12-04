// Bar: where the bar sits, how it looks and how big it is.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services

PageBase {
    title: "Bar"
    stickyHeight: 270

    sticky: Item {
        anchors.fill: parent
        BarPreview { anchors { left: parent.left; leftMargin: Math.max(0, (parent.width - 1000) / 2); top: parent.top } width: 480; height: 270 }
        Label { anchors { right: parent.right; rightMargin: Math.max(0, (parent.width - 1000) / 2); top: parent.top } width: Math.max(0, parent.width - 480 - Math.max(0, (parent.width - 1000) / 2) * 2 - 20)
                wrapMode: Text.WordWrap; color: Theme.textDim; font.pixelSize: 12; text: "A small picture of the bar: position, style and size." }
    }

    SectionHeader { text: "Position and look" }
    RowGroup {
        SelectRow {
            settingPath: "bar.position"
            settingId: "bar.position"
            label: "Bar position"; subtext: "Screen edge."
            options: [{ value: "top", label: "Top" }, { value: "bottom", label: "Bottom" }, { value: "left", label: "Left (vertical)" }, { value: "right", label: "Right (vertical)" }]
            current: Settings.bar.position
            onPicked: v => Settings.set("bar", "position", v)
        }
        SelectRow {
            settingPath: "bar.style"
            settingId: "bar.style"
            label: "Bar style"
            options: [{ value: "islands", label: "Islands" }, { value: "pill", label: "Pill" }, { value: "glass", label: "Glass pill" }, { value: "floating", label: "Floating slab" }, { value: "outline", label: "Outline" }, { value: "neon", label: "Neon outline" }, { value: "tabs", label: "Edge tabs" }, { value: "notch", label: "Centre notch" }, { value: "straight", label: "Straight" }, { value: "fade", label: "Fade" }, { value: "line", label: "Line" }, { value: "dock", label: "Dock" }, { value: "transparent", label: "Transparent" }]
            current: Settings.bar.style
            onPicked: v => Settings.set("bar", "style", v)
        }
        SelectRow {
            settingPath: "bar.height"
            settingId: "bar.size"
            label: "Bar size"
            options: [{ value: 30, label: "Small" }, { value: 36, label: "Normal" }, { value: 44, label: "Large" }, { value: 52, label: "Extra large" }]
            current: Settings.bar.height
            onPicked: v => Settings.set("bar", "height", v)
        }
    }
}
