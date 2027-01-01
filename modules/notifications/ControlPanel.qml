// What is in the quick settings drawer: the switches and sliders, and at the bottom your name and the buttons for Capture,
// Settings and Power. Tab goes through the switches; Escape closes a menu first, then the drawer.
import QtQuick
import Quickshell
import qs.components
import qs.modules.popouts
import qs.services

FocusScope {
    id: panel
    Keys.onEscapePressed: if (quick.menu !== "") quick.fold(); else Notifs.panelOpen = false
    Component.onCompleted: panel.forceActiveFocus()
    readonly property bool low: height < 800

    Flickable {
        x: -12; width: parent.width + 24
        anchors { top: parent.top; bottom: buttons.top; bottomMargin: 16 }
        contentHeight: quick.height
        interactive: contentHeight > height
        clip: interactive
        boundsBehavior: Flickable.StopAtBounds
        QuickSettings { id: quick; x: 12; width: panel.width; low: panel.low }
    }

    Item {
        id: buttons
        anchors.bottom: parent.bottom
        width: parent.width - 24; height: 48                // clear of the cut corner
        Rectangle { width: parent.width; height: 1; color: Theme.surfaceTop }
        Column {
            x: 10; anchors { bottom: parent.bottom }
            Label { text: Quickshell.env("USER"); font.weight: Font.DemiBold }
            Label { visible: SystemStats.uptime !== ""; text: "Up " + SystemStats.uptime; font.pixelSize: 12; color: Theme.textDim }
        }
        Row {
            anchors { right: parent.right; bottom: parent.bottom }
            spacing: 2
            Repeater {
                model: [{ icon: "capture", text: "Capture", open: () => Capture.toggle() },
                        { icon: "settings", text: "Settings", open: () => SettingsState.open = true },
                        { icon: "power_settings_new", text: "Power", open: () => SessionState.open = true }]
                TextButton {
                    required property var modelData
                    width: 40; implicitHeight: 36; quiet: true
                    icon: modelData.icon; tip: modelData.text
                    onClicked: { Notifs.panelOpen = false; modelData.open(); }
                }
            }
        }
    }
}
