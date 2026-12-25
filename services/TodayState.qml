// Whether the Today drawer is open, and which view.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool open: false
    property int view: 0               // 0 Today, 1 Work

    function toggle() { open = !open; }
    function done() { open = false; DashboardState.everything = false; }      // something was chosen in it: get out of the way
    function show(which) { if (which !== undefined) view = Math.max(0, Math.min(1, which)); open = true; }
}
