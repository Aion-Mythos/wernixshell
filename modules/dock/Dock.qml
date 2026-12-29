// The dock: pinned and running apps at the bottom of the screen. It is out of sight until the pointer touches the bottom
// edge and reserves no space. It lies under full-screen windows (layer Top), and is off when the bar is at the bottom.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services
import "../../utils/Dock.js" as Logic
import "../../utils/LaunchRank.js" as Rank

Scope {
    id: root
    // Until the pins are saved, they are the apps you use most.
    readonly property var pins: Settings.dock.pins
        ?? Rank.home(Apps.entries, Settings.launcher.favourites, Apps.counts, 6).map(e => e.id)
    readonly property var windows: LauncherSearch.windows.map(w => ({ appId: w.appId || w.cls, address: w.address }))
    // Without an installed app and without a window there is nothing to show.
    readonly property var items: Logic.items(pins, windows).filter(i => i.windows.length || Apps.byId(i.id))
    readonly property string active: Hyprland.activeToplevel?.address ?? ""

    // The first time the dock shows, the pins are saved, so they stay put as your habits change.
    function keep() { if (Settings.dock.pins === null && pins.length && !Settings.broken) Settings.set("dock", "pins", pins); }
    function open(item) {
        if (!item.windows.length) { Apps.launch(Apps.byId(item.id)); return; }
        Hyprland.dispatch(`hl.dsp.focus({ window = "${LauncherSearch.address({ address: Logic.next(item.windows, active) })}" })`);
    }
    function pin(item) { if (Apps.byId(item.id)) Settings.set("dock", "pins", Logic.toggle(pins, item.id)); }

    Variants {
        model: Settings.dock.on && !Theme.barAtBottom ? Quickshell.screens : []
        PanelWindow {
            id: win
            required property var modelData
            property bool open: false
            readonly property int slot: 56
            readonly property int count: root.items.length
            // Room is left for the side bar and the corner button, on both sides as the dock is centred.
            readonly property int room: modelData.width - 2 * (Theme.barLeft + Theme.barRight + 72)
            readonly property int wide: Math.min(count * (slot + 4) - 4, room - 40)
            screen: modelData
            visible: count > 0
            anchors.bottom: true
            implicitWidth: Math.max(320, wide + 40)
            implicitHeight: 68
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.namespace: "wernixshell-dock"
            mask: Region { item: zone }          // hidden, only a 3 px strip takes the pointer

            Timer { id: leave; interval: 350; onTriggered: win.open = false }
            // Everything is inside the hover item: a sibling on top of it would take the hover away.
            Item {
                id: zone
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: win.open ? win.height : 3
                HoverHandler {
                    onHoveredChanged: {
                        if (!hovered) { leave.restart(); return; }
                        leave.stop(); root.keep(); win.open = true;
                    }
                }

                // A shape made before the window is on the screen is sometimes never painted, so it waits for it.
                Loader {
                    property real shown: win.open ? 1 : 0
                    Behavior on shown { NumberAnimation { duration: Theme.dur(220); easing.type: Theme.ease } }
                    anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: -win.height * (1 - shown) }
                    width: win.wide + 40; height: win.height
                    visible: shown > 0
                    active: win.backingWindowVisible
                    sourceComponent: CutShape {
                        fill: Theme.panel
                        topLeft: 20; topRight: 20
                        ListView {
                            anchors { centerIn: parent }
                            width: win.wide; height: win.slot
                            orientation: ListView.Horizontal; spacing: 4
                            clip: true; boundsBehavior: Flickable.StopAtBounds
                            model: ScriptModel { values: root.items.map(i => i.id) }
                            delegate: DockItem {
                                required property string modelData
                                readonly property var item: root.items.find(i => i.id === modelData) ?? null
                                readonly property var entry: Apps.byId(modelData)
                                size: win.slot
                                name: entry?.name ?? modelData
                                iconName: entry?.icon ?? modelData.toLowerCase()
                                running: (item?.windows.length ?? 0) > 0
                                focused: item?.windows.includes(root.active) ?? false
                                onClicked: if (item) root.open(item)
                                onPinClicked: if (item) root.pin(item)
                            }
                        }
                    }
                }
            }
        }
    }
}
