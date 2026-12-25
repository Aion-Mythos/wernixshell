// The button at the top middle of the screen that opens the biggest dashboard. Low, so it covers next to nothing of the window
// under it; it grows when the pointer is on it. Off in Settings > Bar > Top middle button. It lies under full-screen windows.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.config
import qs.services

Variants {
    model: Settings.bar.topButton ? Quickshell.screens : []
    PanelWindow {
        id: win
        required property var modelData
        screen: modelData
        anchors { top: true }                      // in the middle of the edge
        margins.top: Theme.barTop
        implicitWidth: 132; implicitHeight: 34
        mask: Region { item: tab }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Top
        WlrLayershell.namespace: "wernixshell-topbutton"
        EdgeTab {
            id: tab
            height: hovered ? win.height : 10
            Behavior on height { NumberAnimation { duration: Theme.dur(160); easing.type: Easing.OutCubic } }
            icon: "dashboard"; tip: "Open the biggest dashboard"
            onClicked: DashboardState.everything = true
        }
    }
}
