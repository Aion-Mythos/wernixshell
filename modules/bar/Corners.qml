// The two corners at the right of the screen: push the pointer into one, or click there, and the control panel slides
// out of that side. Off in Settings > Bar > Right corners. They lie under full-screen windows, so games and videos are safe.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

Variants {
    model: Settings.bar.corners ? Quickshell.screens.reduce((all, s) => [...all, { screen: s, top: true }, { screen: s, top: false }], []) : []
    PanelWindow {
        id: corner
        required property var modelData
        screen: modelData.screen
        anchors { right: true; top: modelData.top; bottom: !modelData.top }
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
