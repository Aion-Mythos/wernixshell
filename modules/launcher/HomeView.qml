// What you see before typing: the open windows as a list, and under them the apps you use as a grid. It scrolls as one
// page. The selection index runs through the windows first, then the apps.
import QtQuick
import qs.components
import qs.services

Flickable {
    id: home
    property var apps: []
    property var windows: []
    property int current: 0
    signal activated(var item)
    signal hovered(int index)
    signal menuRequested(int index, real x, real y)

    readonly property int columns: 4

    clip: true
    boundsBehavior: Flickable.StopAtBounds
    contentWidth: width
    contentHeight: page.height

    // Keeps the selected row or tile on screen; the first one shows the heading too.
    function follow() {
        const inApps = current >= windows.length;
        const item = inApps ? tiles.itemAt(current - windows.length) : rows.itemAt(current);
        if (!item) return;
        const y = item.y + (inApps ? grid.y : rows.parent.y);
        if (current === 0) contentY = 0;
        else if (y < contentY) contentY = y;
        else if (y + item.height > contentY + height) contentY = y + item.height - height;
    }
    onCurrentChanged: follow()
    onVisibleChanged: if (visible) contentY = 0

    Column {
        id: page
        width: home.width
        spacing: 8

        Label { text: home.windows.length ? "Open windows" : "No open windows"; font.family: Theme.fontTitle; font.pixelSize: 18 }
        Column {
            width: parent.width
            spacing: 2
            Repeater {
                id: rows
                model: home.windows
                ResultItem {
                    required property var modelData
                    required property int index
                    item: modelData
                    width: home.width; height: 56
                    selected: index === home.current
                    onActivated: home.activated(item)
                    onHovered: home.hovered(index)
                    onMenuRequested: (x, y) => home.menuRequested(index, x, y)
                }
            }
        }
        Item { width: 1; height: 12 }
        Label { text: "Most used"; font.family: Theme.fontTitle; font.pixelSize: 18 }
        Grid {
            id: grid
            columns: home.columns
            Repeater {
                id: tiles
                model: home.apps
                AppTile {
                    required property var modelData
                    required property int index
                    item: modelData
                    width: home.width / home.columns
                    selected: home.windows.length + index === home.current
                    onActivated: home.activated(item)
                    onHovered: home.hovered(home.windows.length + index)
                    onMenuRequested: (x, y) => home.menuRequested(home.windows.length + index, x, y)
                }
            }
        }
        Label {
            visible: home.apps.length === 0
            width: parent.width
            text: "Apps you open will appear here. Press Ctrl+A to see them all."
            wrapMode: Text.Wrap
            color: Theme.textDim
        }
    }
}
