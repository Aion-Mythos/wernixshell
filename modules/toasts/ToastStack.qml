// Draws the toasts: small pills at the bottom centre of the focused monitor. They never take clicks.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.services

Variants {
    model: Quickshell.screens
    PanelWindow {
        required property var modelData
        screen: modelData
        visible: Toasts.items.length > 0 && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
        anchors { bottom: true }
        margins.bottom: Theme.barBottom + 40
        implicitWidth: 380
        implicitHeight: stack.implicitHeight
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "wernixshell-toasts"
        mask: Region {}

        Column {
            id: stack
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 8
            Repeater {
                model: ScriptModel { values: Toasts.items; objectProp: "id" }
                Rectangle {
                    id: toast
                    required property var modelData
                    width: Math.min(380, row.implicitWidth + 36); height: row.implicitHeight + 20
                    anchors.horizontalCenter: parent.horizontalCenter
                    radius: Theme.radius(18)
                    color: Theme.panel
                    border { width: Theme.borderWidth; color: modelData.kind === "warning" ? Theme.error : Theme.outline }
                    opacity: 0
                    Component.onCompleted: opacity = 1                      // fade in
                    Behavior on opacity { NumberAnimation { duration: Theme.dur(160) } }
                    Row {
                        id: row
                        anchors.centerIn: parent
                        spacing: 12
                        Icon { anchors.verticalCenter: parent.verticalCenter; text: toast.modelData.icon; size: 22
                               color: toast.modelData.kind === "warning" ? Theme.error : Theme.accent }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Label { text: toast.modelData.title; font.pixelSize: 14; font.weight: Font.Medium }
                            Label { visible: text !== ""; text: toast.modelData.body; color: Theme.textDim; font.pixelSize: 12 }
                        }
                    }
                }
            }
        }
    }
}
