// Idle screensaver for the lock screen: after a few minutes without input the screen goes near black and only a dim
// clock is left, drifting slowly to a new place every little while so no pixel stays lit (kind to OLED panels).
// Any key or mouse movement wakes it (LockSurface). With reduced motion the clock jumps instead of drifting.
import QtQuick
import qs.components
import qs.config
import qs.services

Item {
    id: saver
    property bool active: false
    property real s: 1
    property date date: new Date()
    opacity: active ? 1 : 0
    visible: opacity > 0.01
    Behavior on opacity { NumberAnimation { duration: Theme.dur(1500); easing.type: Easing.InOutSine } }

    Rectangle { anchors.fill: parent; color: Theme.background }
    Column {
        id: box
        x: 120 * saver.s; y: 120 * saver.s
        spacing: 4 * saver.s
        Label { text: Qt.formatTime(saver.date, Settings.timeFormat); font.family: Theme.fontClock; font.weight: Font.Light; font.pixelSize: 120 * saver.s; color: Qt.alpha(Theme.text, 0.32) }
        Label { anchors.horizontalCenter: parent.horizontalCenter; text: Qt.formatDate(saver.date, "dddd, d MMMM"); font.family: Theme.fontSub; font.pixelSize: 22 * saver.s; font.letterSpacing: 3 * saver.s; color: Qt.alpha(Theme.text, 0.20) }
    }
    NumberAnimation { id: driftX; target: box; property: "x"; duration: Theme.dur(22000); easing.type: Easing.InOutSine }
    NumberAnimation { id: driftY; target: box; property: "y"; duration: Theme.dur(22000); easing.type: Easing.InOutSine }
    Timer {
        interval: 25000; repeat: true; running: saver.visible; triggeredOnStart: true
        onTriggered: {
            const m = 60 * saver.s;
            driftX.to = m + Math.random() * Math.max(0, saver.width - box.width - 2 * m);
            driftY.to = m + Math.random() * Math.max(0, saver.height - box.height - 2 * m);
            driftX.restart(); driftY.restart();
        }
    }
}
