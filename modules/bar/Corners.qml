// The top right corner of the screen: push the pointer into it, or click there, and quick settings slides out of that
// side. The bottom one has a button (CornerButton.qml). Off in Settings > Bar > Right corners. It lies under full-screen
// windows, so games and videos are safe.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

Variants {
    model: Settings.bar.corners ? Quickshell.screens : []
    PanelWindow {
        id: corner
        required property var modelData
        screen: modelData
        anchors { right: true; top: true }
        implicitWidth: 4; implicitHeight: 4
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "wernixshell-corner"
        color: "transparent"
        function show() { Notifs.panelOpen = true; }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: if (!gone.running) rest.restart()
            onExited: rest.stop()
            onClicked: corner.show()
        }
        // The panel lay over the corner. A pointer that is still here when it goes must leave first, or Escape would open it again.
        Connections { target: Notifs; function onPanelOpenChanged() { rest.stop(); if (!Notifs.panelOpen) gone.restart(); } }
        Timer { id: gone; interval: 300 + Theme.dur(400) }
        Timer { id: rest; interval: 120; onTriggered: corner.show() }        // passing by is not enough
    }
}
