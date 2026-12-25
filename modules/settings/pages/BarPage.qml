// Bar: where the bar sits, how it looks, how big it is, and the extras you can add to it.
import QtQuick
import qs.components
import qs.config
import qs.modules.settings
import qs.modules.settings.rows
import qs.services
import "../../../utils/BarStyles.js" as BarStyles

PageBase {
    title: "Bar"
    stickyHeight: 216

    sticky: Item {
        anchors.fill: parent
        BarPreview { anchors { left: parent.left; top: parent.top } width: 384; height: 216 }
        Label { anchors { left: parent.left; leftMargin: 404; right: parent.right; top: parent.top } wrapMode: Text.WordWrap
                color: Theme.textDim; font.pixelSize: 12; text: "A small picture of the bar: position, style and size." }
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
            label: "Bar style"; subtext: BarStyles.list.find(s => s.value === current)?.note ?? ""
            options: BarStyles.list
            current: BarStyles.current(Settings.bar.style)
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

    SectionHeader { text: "Workspaces"; description: "Click one to go there, scroll for the next, right click for the overview." }
    RowGroup {
        ToggleRow {
            settingPath: "bar.appIcons"
            settingId: "bar.appIcons"
            text: "App icons on workspaces"; subtext: "The open apps on each workspace, instead of a dot. A full bar shows fewer."
            checked: Settings.bar.appIcons
            onToggled: v => Settings.set("bar", "appIcons", v)
        }
    }

    SectionHeader { text: "Screen edges" }
    RowGroup {
        ToggleRow {
            settingPath: "bar.corners"
            settingId: "bar.corners"
            text: "Right corners"; subtext: "Push the pointer into the top or bottom right corner to open the control panel."
            checked: Settings.bar.corners
            onToggled: v => Settings.set("bar", "corners", v)
        }
        ToggleRow {
            settingPath: "bar.topButton"
            settingId: "bar.topButton"
            text: "Top middle button"; subtext: "A small button at the top middle of the screen that opens the biggest dashboard."
            checked: Settings.bar.topButton
            onToggled: v => Settings.set("bar", "topButton", v)
        }
    }

    SectionHeader { text: "Extras"; description: "More things for the bar. All off by default." }
    RowGroup {
        ToggleRow {
            settingPath: "bar.media"
            settingId: "bar.media"
            text: "Now playing"; subtext: "The song. Point at it for the controls, click to pause."
            checked: Settings.bar.media
            onToggled: v => Settings.set("bar", "media", v)
        }
        ToggleRow {
            settingPath: "bar.stats"
            settingId: "bar.stats"
            text: "Processor and memory"; subtext: "How busy they are, in percent."
            checked: Settings.bar.stats
            onToggled: v => Settings.set("bar", "stats", v)
        }
        ToggleRow {
            settingPath: "bar.title"
            settingId: "bar.title"
            text: "Window title"; subtext: "The name of the window you are in. Not in a vertical bar."
            checked: Settings.bar.title
            onToggled: v => Settings.set("bar", "title", v)
        }
    }
}
