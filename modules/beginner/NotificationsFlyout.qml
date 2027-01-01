// The notifications, above the clock.
import QtQuick
import qs.components
import qs.modules.beginner
import qs.modules.notifications
import qs.services

Flyout {
    name: "notifications"
    open: BeginnerState.notificationsOpen
    cardWidth: 360; cardHeight: 600
    onCloseRequested: BeginnerState.notificationsOpen = false

    FocusScope {
        Component.onCompleted: list.forceActiveFocus()
        Label { id: title; height: 32; text: "Notifications"; font.family: Theme.fontTitle; font.pixelSize: 22 }
        TextButton { visible: list.count > 0; anchors { right: parent.right; verticalCenter: title.verticalCenter } text: "Clear all"; onClicked: Notifs.clearAll() }
        NotifList {
            id: list
            anchors { top: title.bottom; topMargin: 8; bottom: parent.bottom; left: parent.left; right: parent.right; leftMargin: -12; rightMargin: -12 }
        }
    }
}
