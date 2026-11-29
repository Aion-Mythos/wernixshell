// Keep awake: while on, the idle timers (screen off, suspend) in modules/idle do nothing.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool on: false
    function toggle() { on = !on; }
}
