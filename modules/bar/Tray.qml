// System tray icons. Left click = activate, right click = the app's menu.
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import qs.services

Grid {
    id: tray
    rows: Theme.barVertical ? -1 : 1; columns: Theme.barVertical ? 1 : -1
    spacing: 10
    visible: SystemTray.items.values.length > 0

    Repeater {
        model: SystemTray.items   // live list; updates as apps appear/disappear
        Item {
            id: entry
            required property var modelData   // one SystemTrayItem
            width: 18; height: 18

            IconImage { anchors.fill: parent; source: entry.modelData.icon }

            // Popup anchor that shows the item's own menu.
            QsMenuAnchor {
                id: menu
                menu: entry.modelData.menu
                anchor.item: entry
                anchor.edges: Theme.barAtBottom ? Edges.Top : Edges.Bottom
                anchor.gravity: Theme.barAtBottom ? Edges.Top : Edges.Bottom
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: mouse => {
                    if (mouse.button === Qt.LeftButton && !entry.modelData.onlyMenu)
                        entry.modelData.activate();
                    else if (entry.modelData.hasMenu)
                        menu.open();
                }
            }
        }
    }
}
