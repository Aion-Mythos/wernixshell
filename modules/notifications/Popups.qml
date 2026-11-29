// Popup stack in the top-right corner, below the bar, on the focused monitor only.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

Variants {
    model: Quickshell.screens
    PanelWindow {
        required property var modelData
        screen: modelData
        visible: Notifs.popups.length > 0 && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
        anchors { top: true; right: true }
        margins { top: Theme.barTop + 8; right: 12 + Theme.barRight }    // top right, under the bar when the bar is at the top
        implicitWidth: 360
        implicitHeight: stack.implicitHeight
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay

        Column {
            id: stack
            spacing: 8
            Repeater {
                // ScriptModel keeps existing cards (and their timers) when the list changes; a bare array would rebuild them all.
                model: ScriptModel { values: Notifs.popups; objectProp: "id" }
                NotifCard { required property var modelData; rec: modelData; popup: true }
            }
        }
    }
}
