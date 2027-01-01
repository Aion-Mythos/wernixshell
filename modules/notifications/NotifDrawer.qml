// The notifications in Ricer's Dream: the bell in the bar opens them, in the drawer.
// Keys: the arrows move through them, Enter opens one, Delete removes it, Escape closes a reply first, then the drawer.
import QtQuick
import Quickshell
import qs.components
import qs.services

Variants {
    model: Quickshell.screens
    DrawerWindow {
        id: win
        name: "notifications"; open: Notifs.drawerOpen; drawerWidth: 360
        escapes: false
        onCloseRequested: Notifs.drawerOpen = false
        Loader { anchors.fill: parent; active: win.showing; focus: true; sourceComponent: drawer }
        Component {
            id: drawer
            FocusScope {
                Keys.onEscapePressed: Notifs.drawerOpen = false
                Component.onCompleted: list.forceActiveFocus()
                // The keyboard goes back to the list after a reply. To its content: the list itself would hand it on to the hidden reply field.
                Connections { target: Notifs; function onReplyCardChanged() { if (!Notifs.replyCard) list.contentItem.forceActiveFocus(); } }

                Label { id: title; height: 32; text: "Notifications"; font.family: Theme.fontTitle; font.pixelSize: 22 }
                Row {
                    anchors { right: parent.right; verticalCenter: title.verticalCenter }
                    spacing: 4
                    TextButton { anchors.verticalCenter: parent.verticalCenter; visible: list.count > 0; text: "Clear all"; onClicked: Notifs.clearAll() }
                    TextButton { width: 40; implicitHeight: 36; quiet: !Notifs.dnd; icon: Notifs.dnd ? "notifications_off" : "notifications"
                                 tip: Notifs.dnd ? "Do not disturb is on" : "Do not disturb"; onClicked: Notifs.dnd = !Notifs.dnd }
                }
                NotifList {
                    id: list
                    anchors { top: title.bottom; topMargin: 8; bottom: parent.bottom; left: parent.left; right: parent.right; leftMargin: -12; rightMargin: -12 }
                }
            }
        }
    }
}
