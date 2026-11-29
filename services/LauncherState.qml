// Whether the launcher is open. Bar button and the global shortcut both flip this.
pragma Singleton
import Quickshell

Singleton {
    property bool open: false
    function toggle() { open = !open; }
}
