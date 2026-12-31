// One app in a grid: its icon on a hexagon with the name under it. The selected one has an accent hexagon; a small
// hexagon beside it means the app is running, and a badge counts its unread notifications.
import QtQuick
import qs.components
import qs.modules.dock
import qs.services
import "../../utils/Badges.js" as Badges

Item {
    id: tile
    required property var item          // a launcher item, see services/LauncherSearch
    property bool selected: false
    property bool showStar: false       // mark favourites (where they are not already first)
    readonly property int unread: AppBadges.counts[item.entry?.id ?? ""] ?? 0
    signal activated()
    signal hovered()
    signal menuRequested(real x, real y)

    height: 124
    Accessible.role: Accessible.Button
    Accessible.name: Badges.spoken(item.name, unread)
    Accessible.onPressAction: activated()

    Hex {
        id: plate
        y: 2
        anchors.horizontalCenter: parent.horizontalCenter
        size: 80; fill: tile.selected ? Theme.accent : Theme.surfaceHigh
    }
    AppIcon { id: picture; anchors.centerIn: plate; size: 40; iconName: tile.item.iconName ?? ""; label: tile.item.name }
    AppBadge { icon: picture; count: tile.unread; ring: tile.selected ? Theme.panel : plate.fill }
    Label {
        anchors { top: plate.bottom; topMargin: 4; horizontalCenter: parent.horizontalCenter }
        width: tile.width - 8
        text: tile.item.name; textFormat: Text.PlainText
        horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignTop
        wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
        color: tile.selected ? Theme.accent : Theme.text
        lineHeight: 1
    }
    Hex {      // running
        visible: tile.item.windows.length > 0
        anchors { left: plate.right; leftMargin: -10; bottom: plate.bottom; bottomMargin: 6 }
        size: 14; fill: Theme.accent; line: Theme.background; lineWidth: 2
    }
    Icon {
        visible: tile.showStar && tile.item.entry && Apps.isFavourite(tile.item.entry.id)
        anchors { right: plate.left; rightMargin: -10; top: plate.top }
        text: "star"; size: 14; color: Theme.textDim
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: tile.hovered()       // only real mouse movement takes the selection, not opening under the pointer
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                const p = tile.mapToItem(null, mouse.x, mouse.y);   // null = the window, so the panel can place its menu
                tile.menuRequested(p.x, p.y);
            } else tile.activated();
        }
    }
}
