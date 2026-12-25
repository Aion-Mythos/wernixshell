// The top right corner of the screen: push the pointer into it, or click there, and the control panel slides out of that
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
        function show() { if (Notifs.panelOpen) return; Notifs.panelFromRight = true; Notifs.panelOpen = true; }
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            onEntered: rest.restart()
            onExited: rest.stop()
            onClicked: corner.show()
        }
        Timer { id: rest; interval: 120; onTriggered: corner.show() }        // passing by is not enough
    }
}
