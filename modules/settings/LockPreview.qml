// A live, scaled copy of the real lock surface for the Lock Screen page. It is LockSurface itself in `preview` mode
// (no password check, no power buttons, made-up data), drawn at 1920 x 1080 and shrunk to fit, so what you see here is
// what the lock screen will look like. Every change in the page shows up at once.
import QtQuick
import qs.components
import qs.modules.lock
import qs.services

Item {
    id: root
    property string mode: "password"          // "welcome" | "password" | "saver"
    function replayLock() { surf.playEnterDemo(); }
    function playUnlock() { surf.playUnlockDemo(); }
    function wrongPassword() { mode = "password"; surf.notice = "Wrong password"; clearNotice.restart(); }
    Timer { id: clearNotice; interval: 1600; onTriggered: surf.notice = "" }

    implicitWidth: 480; implicitHeight: 270
    Rectangle {
        id: frame
        anchors.fill: parent
        radius: Theme.radius(14)
        color: Theme.background
        clip: true
        LockSurface {
            id: surf
            width: 1920; height: 1080
            scale: frame.width / 1920
            transformOrigin: Item.TopLeft
            preview: true
            previewOpen: root.mode !== "welcome"
            previewSaver: root.mode === "saver"
        }
    }
    Rectangle { anchors.fill: parent; radius: Theme.radius(14); color: "transparent"; border { width: 1; color: Qt.alpha(Theme.text, 0.18) } }
}
