// Workspace dots stacked top to bottom, for the vertical bar. Same idea as Workspaces.qml: the active one is a long
// accent pill, occupied ones are filled, empty ones are dim. Scratchpad icons follow.
import QtQuick
import Quickshell.Hyprland
import qs.components
import qs.services

Column {
    spacing: 6
    readonly property string shownSpecial: Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? ""
    readonly property var specials: Hyprland.workspaces.values.filter(w => w.name.startsWith("special:"))
    readonly property var specialIcons: ({ music: "music_note", communication: "chat", sysmon: "monitoring", todo: "checklist" })

    Repeater {
        model: 5
        Rectangle {
            required property int index
            anchors.horizontalCenter: parent.horizontalCenter
            readonly property int wsId: index + 1
            readonly property bool active: Hyprland.focusedWorkspace?.id === wsId
            readonly property bool occupied: Hyprland.workspaces.values.some(w => w.id === wsId)
            width: 10; height: active ? 22 : 10; radius: 5
            color: active ? Theme.accent : occupied ? Theme.textDim : Theme.outline
            Behavior on height { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
            MouseArea { anchors.fill: parent; anchors.margins: -4; onClicked: Hyprland.dispatch(`hl.dsp.focus({ workspace = "${parent.wsId}" })`) }
        }
    }
    Repeater {
        model: parent ? specials : []
        Rectangle {
            id: sp
            required property var modelData
            readonly property string shortName: modelData.name.slice("special:".length)
            readonly property bool shown: modelData.name === shownSpecial
            anchors.horizontalCenter: parent.horizontalCenter
            width: 20; height: 20; radius: 10
            color: shown ? Theme.accent : Theme.surface
            Icon { anchors.centerIn: parent; text: specialIcons[sp.shortName] ?? "star"; size: 13; color: sp.shown ? Theme.textOnAccent : Theme.textDim }
            MouseArea { anchors.fill: parent; onClicked: Hyprland.dispatch(`hl.dsp.workspace.toggle_special("${sp.shortName}")`) }
        }
    }
}
