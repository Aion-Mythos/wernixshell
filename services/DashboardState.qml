// Whether the dashboard is open, and the biggest one that has everything (modules/everything).
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool open: false
    property bool everything: false
    readonly property bool showing: open || everything
    property bool picking: false          // the profile-picture chooser is open
    property string cropFile: ""          // for tests: start the crop step on this picture
    signal cropSave()                     // for tests: same as pressing "Use picture"
    property int faceVersion: 0           // goes up when the picture changes, so images reload

    function toggle() { open = !open; }
    function close() { open = false; everything = false; }
}
