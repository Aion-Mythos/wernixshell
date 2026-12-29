// What is open in the Beginner Friendly layout and has no state of its own elsewhere. The Start menu follows
// LauncherState and quick settings follow Notifs.panelOpen.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool notificationsOpen: false
    function closeAll() { notificationsOpen = false; }
}
