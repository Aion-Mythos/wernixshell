// Five fixed workspace dots, stacked when the bar is vertical. Active = long accent pill, occupied = filled, empty = dim.
// After them, one icon per "special workspace" that has windows (scratchpads such as music or chat). The one that is
// showing is highlighted; click an icon to show or hide that scratchpad. Without this you can't hide a scratchpad
// that opened on top of everything.
// shortcut: fixed 1-5, extend (or make dynamic from Hyprland.workspaces) if you use more.
import QtQuick
import Quickshell.Hyprland
import qs.components
import qs.services

Grid {
    id: dots
    readonly property bool vertical: Theme.barVertical
    rows: vertical ? -1 : 1; columns: vertical ? 1 : -1
    horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    spacing: 6
    // Which scratchpad is showing on the focused monitor ("special:music"), or "".
    readonly property string shownSpecial: Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? ""
    readonly property var specials: Hyprland.workspaces.values.filter(w => w.name.startsWith("special:"))
    readonly property var specialIcons: ({ music: "music_note", communication: "chat", sysmon: "monitoring", todo: "checklist" })

    Repeater {
        model: 5
        Rectangle {
            required property int index
            readonly property int wsId: index + 1
            readonly property bool active: Hyprland.focusedWorkspace?.id === wsId
            readonly property bool occupied: Hyprland.workspaces.values.some(w => w.id === wsId)

            width: active && !dots.vertical ? 22 : 10
            height: active && dots.vertical ? 22 : 10
            radius: 5
            color: active ? Theme.accent : occupied ? Theme.textDim : Theme.outline
            Behavior on width { NumberAnimation { duration: Theme.dur(150); easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: Theme.dur(150); easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                anchors.margins: -4          // bigger click target than the dot
                // Hyprland 0.57+ with a Lua config takes Lua dispatchers, not the old "workspace N" text.
                onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = "${parent.wsId}" })`)
            }
        }
    }

    Repeater {
        model: parent ? specials : []
        Rectangle {
            id: sp
            required property var modelData
            readonly property string shortName: modelData.name.slice("special:".length)
            readonly property bool shown: modelData.name === shownSpecial
            width: 20; height: 20; radius: 10                // a round chip
            color: shown ? Theme.accent : Theme.surface
            Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
            Icon { anchors.centerIn: parent; text: specialIcons[sp.shortName] ?? "star"; size: 13; color: sp.shown ? Theme.textOnAccent : Theme.textDim }
            MouseArea {
                anchors.fill: parent
                onClicked: Hyprland.dispatch(`hl.dsp.workspace.toggle_special("${sp.shortName}")`)
            }
        }
    }
}
