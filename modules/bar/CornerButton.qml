// The button in the bottom right corner of the screen that opens the control panel: quick settings and notifications. It
// is out of sight until the pointer comes to the corner, and only a click opens the panel. Not there when the bar is at the bottom, and off, with the top
// corner (Corners.qml), in Settings > Bar > Right corners. It lies under full-screen windows.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services

Variants {
    model: Settings.bar.corners && !Theme.barAtBottom ? Quickshell.screens : []
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        visible: !Notifs.panelOpen
        anchors { right: true; bottom: true }
        margins.right: Theme.barRight
        implicitWidth: 60; implicitHeight: 60
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "wernixshell-cornerbutton"
        function press() { Notifs.panelFromRight = true; Notifs.panelOpen = true; }
        MouseArea {
            id: over
            anchors.fill: parent
            hoverEnabled: true; cursorShape: Qt.PointingHandCursor
            onClicked: win.press()
            Accessible.role: Accessible.Button
            Accessible.name: "Open quick settings"
            Accessible.onPressAction: win.press()
            // A shape made before the window is on the screen is sometimes never painted, so it waits for it.
            Loader {
                property real away: over.containsMouse ? 0 : 60
                x: away; y: away
                Behavior on away { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
                active: win.backingWindowVisible
                sourceComponent: CutShape {
                    width: 60; height: 60; topLeft: 24; fill: Theme.accent
                    Icon { anchors { centerIn: parent; horizontalCenterOffset: 3; verticalCenterOffset: 3 } text: "tune"; size: 20; color: Theme.textOnAccent }
                }
            }
        }
    }
}
