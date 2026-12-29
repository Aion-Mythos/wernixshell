// The pinned and running apps of the taskbar. Left click opens or focuses, right click pins or unpins. With more apps
// than there is room for, the row scrolls.
import QtQuick
import Quickshell
import qs.config
import qs.modules.dock
import qs.services

ListView {
    id: list
    property real room: 400
    readonly property var pins: Settings.beginner.pins ?? Apps.dockPins
    readonly property var items: DockApps.items(pins, true)

    // From the count, as in the dock: a list 0 px wide makes no delegates, so its contentWidth would stay 0.
    width: Math.max(0, Math.min(items.length * 44 - 4, room)); height: 40
    // As in the dock: what is pinned by default is written down on first use, so the icons stop moving.
    function keep() { if (Settings.beginner.pins === null && pins.length && !Settings.broken) Settings.set("beginner", "pins", pins); }
    HoverHandler { onHoveredChanged: if (hovered) list.keep() }
    orientation: ListView.Horizontal; spacing: 4
    clip: true; boundsBehavior: Flickable.StopAtBounds
    model: ScriptModel { values: list.items.map(i => i.id) }
    delegate: DockItem {
        required property string modelData
        readonly property var item: list.items.find(i => i.id === modelData) ?? null
        readonly property var entry: Apps.byId(modelData)
        size: 40
        name: entry?.name ?? modelData
        iconName: entry?.icon ?? modelData.toLowerCase()
        running: (item?.windows.length ?? 0) > 0
        focused: item?.windows.includes(DockApps.active) ?? false
        onClicked: if (item) DockApps.open(item)
        onPinClicked: {
            const next = DockApps.toggled(list.pins, modelData);
            if (next !== list.pins) Settings.set("beginner", "pins", next);
        }
    }
}
