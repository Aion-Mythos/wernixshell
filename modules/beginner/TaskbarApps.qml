// The pinned and running apps of the taskbar. Left click opens or focuses, right click pins or unpins. With more apps
// than there is room for, the wheel scrolls the row, arrows
// at its ends show there is more, and the focused app is brought into view.
import QtQuick
import Quickshell
import qs.components
import qs.config
import qs.modules.dock
import qs.modules.windows
import qs.services
import "../../utils/Layout.js" as Layout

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
    AppPreviews {
        id: previews
        bar: list.QsWindow.window
        room: bar?.width ?? 0; screenHeight: bar?.screen?.height ?? 1080
    }
    orientation: ListView.Horizontal; spacing: 4
    clip: true; boundsBehavior: Flickable.StopAtBounds
    WheelHandler {
        acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
        onWheel: e => list.contentX = list.originX + Layout.scrolled(list.contentX - list.originX, e.angleDelta.y || e.angleDelta.x, list.contentWidth, list.width)
    }
    Connections {
        target: DockApps
        function onActiveChanged() {
            const i = list.items.findIndex(x => x.windows.includes(DockApps.active));
            if (i >= 0) list.positionViewAtIndex(i, ListView.Contain);
        }
    }
    Repeater {
        model: [{ icon: "chevron_left", left: true }, { icon: "chevron_right", left: false }]
        Rectangle {
            required property var modelData
            parent: list                                 // stands still while the row moves
            z: 2; width: 14; height: list.height
            x: modelData.left ? 0 : list.width - width
            visible: modelData.left ? list.contentX > list.originX + 1 : list.contentX < list.originX + list.contentWidth - list.width - 1
            color: Theme.panel
            Icon { anchors.centerIn: parent; text: parent.modelData.icon; size: 16; color: Theme.text }
        }
    }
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
        unread: AppBadges.counts[modelData] ?? 0
        onHoveredChanged: hovered ? previews.enter(this, modelData) : previews.leave(modelData)
        onClicked: { previews.dismiss(); if (item) DockApps.open(item); }
        onPinClicked: {
            previews.dismiss();
            const next = DockApps.toggled(list.pins, modelData);
            if (next !== list.pins) Settings.set("beginner", "pins", next);
        }
    }
}
