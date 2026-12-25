// Whether the workspace overview is open.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool open: false
    function toggle() { open = !open; }
}
