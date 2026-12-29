// Where you are: the workspaces, each with the icons of its apps (Settings > Bar > App icons; without them, a dot). The
// current one has its number on the accent colour, empty ones are small dots. 1 to 5 are always there,
// higher and named ones while they are in use. When there is little room each shows fewer icons.
// Click to go there, scroll for the one before or after, right click for the overview.
// After them, one icon per "special workspace" that has windows (scratchpads such as music or chat). The one that is
// showing is highlighted; click an icon to show or hide that scratchpad. Without this you can't hide a scratchpad
// that opened on top of everything.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.services
import "../../utils/Bar.js" as Logic
import "../../utils/Overview.js" as Layout

Grid {
    id: spaces
    property int room: 400                    // the length they may take, in the bar's direction
    readonly property bool vertical: Theme.barVertical
    rows: vertical ? -1 : 1; columns: vertical ? 1 : -1
    horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    spacing: 6
    // Which scratchpad is showing on the focused monitor ("special:music"), or "".
    readonly property string shownSpecial: Hyprland.focusedMonitor?.lastIpcObject?.specialWorkspace?.name ?? ""
    readonly property var all: Layout.workspaces(Hyprland.workspaces.values.map(w => ({ id: w.id, name: w.name })))
    readonly property var list: all.filter(w => !w.special)
    readonly property var specials: all.filter(w => w.special)
    readonly property var specialIcons: ({ music: "music_note", communication: "chat", sysmon: "monitoring", todo: "checklist" })

    readonly property int current: list.findIndex(w => w.id === Hyprland.focusedWorkspace?.id)
    // The apps on each workspace, every app once.
    readonly property var apps: list.map(w => !Settings.bar.appIcons ? [] : [...new Set(Hyprland.toplevels.values
        .filter(t => t.workspace?.id === w.id).map(t => t.wayland?.appId || (t.lastIpcObject?.class ?? "")))].filter(a => a !== ""))
    readonly property int iconsEach: Logic.iconsEach(apps.map(a => a.length), current, room - specials.length * 26, spacing)

    function goTo(ws) {
        if (!ws) return;
        if (shownSpecial !== "") Hyprland.dispatch(`hl.dsp.workspace.toggle_special(${JSON.stringify(shownSpecial.slice("special:".length))})`);
        Hyprland.dispatch(`hl.dsp.focus({ workspace = ${JSON.stringify(Layout.target(ws))} })`);
    }

    TapHandler { acceptedButtons: Qt.RightButton; onTapped: OverviewState.toggle() }
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        property int turned: 0                       // a touchpad sends many small steps: one notch is 120
        onWheel: event => {
            turned += event.angleDelta.y;
            if (Math.abs(turned) < 120) return;
            spaces.goTo(spaces.list[spaces.current + (turned > 0 ? -1 : 1)]);
            turned = 0;
        }
    }

    Repeater {
        model: spaces.list.length
        Rectangle {
            id: space
            required property int index
            readonly property var ws: spaces.list[index] ?? null
            readonly property bool active: index === spaces.current
            readonly property bool occupied: Hyprland.workspaces.values.some(w => w.id === ws?.id)
            readonly property var icons: (spaces.apps[index] ?? []).slice(0, spaces.iconsEach)
            readonly property bool shift: active && icons.length > 0         // the number sits closer to its end than the icons
            readonly property int along: Logic.length(icons.length, active)
            readonly property int across: active || icons.length > 0 ? 24 : 8

            width: spaces.vertical ? across : along
            height: spaces.vertical ? along : across
            radius: Theme.radius(8)
            color: icons.length === 0 ? "transparent" : active ? Qt.alpha(Theme.barMark, 0.3) : Theme.barTile
            Behavior on width { NumberAnimation { duration: Theme.dur(150); easing.type: Theme.ease } }
            Behavior on height { NumberAnimation { duration: Theme.dur(150); easing.type: Theme.ease } }

            // Without icons a hexagon: small and hollow when empty, solid when in use.
            Hex {
                visible: !space.active && space.icons.length === 0
                anchors.centerIn: parent
                size: space.occupied ? 13 : 10; fill: space.occupied ? Theme.barDim : "transparent"
                line: space.occupied ? "transparent" : Theme.barDim; lineWidth: space.occupied ? 0 : 1.5
            }
            Grid {
                anchors { centerIn: parent; horizontalCenterOffset: space.shift && !spaces.vertical ? -2 : 0; verticalCenterOffset: space.shift && spaces.vertical ? -2 : 0 }
                rows: spaces.vertical ? -1 : 1; columns: spaces.vertical ? 1 : -1
                horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
                spacing: 2
                Hex {
                    visible: space.active
                    size: 26; fill: Theme.barMark
                    Label { anchors { centerIn: parent; verticalCenterOffset: 1 } font.weight: Font.Bold; color: Theme.barOnMark
                        text: !space.ws ? "" : space.ws.id > 0 ? space.ws.id : space.ws.name.charAt(0).toUpperCase() }
                }
                Repeater {
                    model: space.icons
                    AppIcon { required property string modelData
                              size: 16; label: modelData; iconName: DesktopEntries.heuristicLookup(modelData)?.icon ?? modelData.toLowerCase() }
                }
            }
            MouseArea {
                anchors.centerIn: parent             // as tall as the bar, and without gaps between them
                width: parent.width + 6; height: parent.height + 6
                onClicked: spaces.goTo(space.ws)
            }
        }
    }

    Repeater {
        model: spaces.specials
        Rectangle {
            id: sp
            required property var modelData
            readonly property string shortName: modelData.name.slice("special:".length)
            readonly property bool shown: modelData.name === spaces.shownSpecial
            width: 22; height: 22; radius: Theme.radius(8)
            color: shown ? Theme.barMark : Theme.barTile
            Behavior on color { ColorAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
            Icon { anchors.centerIn: parent; text: spaces.specialIcons[sp.shortName] ?? "star"; size: 13; color: sp.shown ? Theme.barOnMark : Theme.barDim }
            MouseArea {
                anchors.fill: parent
                onClicked: Hyprland.dispatch(`hl.dsp.workspace.toggle_special(${JSON.stringify(sp.shortName)})`)
            }
        }
    }
}
