// Quick settings above the taskbar's status button: the control panel's switches and sliders, and the buttons for
// Capture, Settings and Power. It follows Notifs.panelOpen, so the same keybinds and IPC calls open it.
import QtQuick
import qs.components
import qs.modules.beginner
import qs.modules.notifications
import qs.modules.popouts
import qs.services

Flyout {
    name: "quicksettings"
    open: Notifs.panelOpen
    cardWidth: 440; cardHeight: 660
    onCloseRequested: Notifs.panelOpen = false

    Item {
        id: panel
        readonly property bool low: height < 720

        Flickable {
            x: -12; width: parent.width + 24
            anchors { top: parent.top; bottom: buttons.top; bottomMargin: 8 }
            contentHeight: quick.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            QuickSettings { id: quick; x: 12; width: panel.width; low: panel.low }
        }
        Row {
            id: buttons
            anchors { right: parent.right; bottom: parent.bottom }
            spacing: 2
            Repeater {
                model: [{ icon: "capture", text: "Capture", run: () => Capture.toggle() },
                        { icon: "settings", text: "Settings", run: () => SettingsState.open = true },
                        { icon: "power_settings_new", text: "Power", run: () => SessionState.open = true }]
                TextButton {
                    required property var modelData
                    width: 40; implicitHeight: 36; quiet: true
                    icon: modelData.icon; tip: modelData.text
                    onClicked: { Notifs.panelOpen = false; modelData.run(); }
                }
            }
        }
    }
}
