// Draws the toasts: small cut blocks that rise from the bottom edge of the focused monitor. A warning is a solid red one.
// They never take clicks.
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
        margins.bottom: Theme.barBottom + 24
        implicitWidth: 420
        implicitHeight: Math.max(1, stack.implicitHeight)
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
                CutShape {
                    id: toast
                    required property var modelData
                    readonly property bool warning: modelData.kind === "warning"
                    readonly property color ink: warning ? Theme.c("onError") : Theme.text
                    property real shown: 0
                    Component.onCompleted: shown = 1
                    Behavior on shown { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutQuint } }
                    transform: Translate { y: 40 * (1 - toast.shown) }
                    opacity: shown
                    width: words.x + words.width + 28; height: Math.max(60, words.implicitHeight + 24)
                    anchors.horizontalCenter: parent.horizontalCenter
                    fill: warning ? Theme.error : Theme.panel
                    topLeft: 16; topRight: 16; bottomLeft: 16; bottomRight: 16
                    Hex {
                        id: mark
                        x: 14; anchors.verticalCenter: parent.verticalCenter
                        size: 40; fill: toast.warning ? toast.ink : Theme.accent
                        Icon { anchors.centerIn: parent; text: toast.modelData.icon; size: 20; color: toast.warning ? Theme.error : Theme.textOnAccent }
                    }
                    Column {
                        id: words
                        anchors.verticalCenter: parent.verticalCenter
                        x: mark.x + mark.width + 14
                        width: Math.min(420 - x - 28, Math.max(title.implicitWidth, more.implicitWidth))
                        Label { id: title; width: parent.width; elide: Text.ElideRight; textFormat: Text.PlainText; text: toast.modelData.title; font.pixelSize: 15; font.weight: Font.DemiBold; color: toast.ink }
                        Label { id: more; width: parent.width; visible: text !== ""; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight; textFormat: Text.PlainText
                                text: toast.modelData.body; color: toast.warning ? toast.ink : Theme.textDim }
                    }
                }
            }
        }
    }
}
