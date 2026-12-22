// History panel (opened from the bar bell). Click outside to close.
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
        visible: Notifs.panelOpen && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay

        MouseArea { anchors.fill: parent; onClicked: Notifs.panelOpen = false }

        Rectangle {
            id: panel
            anchors { top: parent.top; right: parent.right; topMargin: Theme.barTop + 8; rightMargin: 12 + Theme.barRight }
            width: 392
            // As tall as header + all rows, but never taller than the screen minus margins.
            height: Math.min(parent.height - 80, header.height + list.contentHeight + 24)
            radius: Theme.radius(18)
            color: Theme.panel
            border { width: Theme.borderWidth; color: Theme.outline }

            Row {
                id: header
                x: 16; height: 48; width: parent.width - 32
                Label { text: "Notifications"; font.pixelSize: 15; font.weight: Font.DemiBold
                        width: parent.width - 120; anchors.verticalCenter: parent.verticalCenter }
                // Do Not Disturb toggle
                Pill {
                    anchors.verticalCenter: parent.verticalCenter
                    color: Notifs.dnd ? Theme.accent : Theme.surface
                    Icon { text: Notifs.dnd ? "notifications_off" : "notifications"; size: 16; color: Notifs.dnd ? Theme.textOnAccent : Theme.text }
                    onClicked: Notifs.dnd = !Notifs.dnd
                }
                Pill {
                    anchors.verticalCenter: parent.verticalCenter
                    Label { text: "Clear" }
                    onClicked: Notifs.clearAll()
                }
            }

            // ListView only builds the rows on screen (cheap for long histories); contentHeight is the total row height.
            ListView {
                id: list
                y: header.height
                x: 16
                width: parent.width - 32
                height: parent.height - header.height - 12
                spacing: 8
                clip: true
                model: ScriptModel { values: Notifs.history; objectProp: "id" }
                delegate: NotifCard { required property var modelData; rec: modelData; width: list.width }
                Label {
                    anchors.centerIn: parent
                    visible: list.count === 0
                    text: "Nothing here"; color: Theme.textDim
                }
            }
        }
    }
}
