// Clipboard history: everything you copied (text and pictures) in a glass panel. Click an entry to copy it again;
// the cross deletes it; "Clear all" empties the history. The history itself is kept by cliphist, which your Hyprland
// config starts (wl-paste --watch cliphist store). Open it with:
//   qs -c wernixshell ipc call clipboard toggle      or      hl.bind("SUPER + V", hl.dsp.global("wernixshell:clipboard"))
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.services

Scope {

    GlobalShortcut { appid: "wernixshell"; name: "clipboard"; description: "Open the clipboard history"; onPressed: ClipboardState.toggle() }
    IpcHandler { target: "clipboard"; function toggle(): void { ClipboardState.toggle(); } }

    // Read the history each time the panel opens.
    Connections { target: ClipboardState; function onOpenChanged() { if (ClipboardState.open) { ClipboardHistory.query = ""; ClipboardHistory.refresh(); } } }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: (ClipboardState.open || panel.opacity > 0) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-launcher"                 // shares the launcher's blur rule
            WlrLayershell.keyboardFocus: ClipboardState.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.background, 0.45); opacity: ClipboardState.open ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.dur(150) } } }
            MouseArea { anchors.fill: parent; enabled: ClipboardState.open; onClicked: ClipboardState.open = false }
            Shortcut { sequence: "Escape"; enabled: ClipboardState.open; onActivated: ClipboardState.open = false }

            Glass {
                id: panel
                anchors.centerIn: parent
                width: 560; height: Math.min(parent.height - 160, 680)
                radius: Theme.radius(30); tone: Theme.background; glassLevel: 0.9
                opacity: ClipboardState.open ? 1 : 0
                scale: ClipboardState.open ? 1 : 0.96
                Behavior on opacity { NumberAnimation { duration: Theme.dur(150); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: Theme.dur(170); easing.type: Easing.OutCubic } }
                MouseArea { anchors.fill: parent }                        // clicks inside must not close it

                Row {
                    id: head
                    x: 22; y: 20; width: parent.width - 44; spacing: 12
                    Label { id: title; anchors.verticalCenter: parent.verticalCenter; text: "Clipboard"; font.family: Theme.fontSerif; font.pixelSize: 30 }
                    TextBox {
                        id: search
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - title.width - 12 - 104 - 12
                        onTextChanged: ClipboardHistory.query = text
                        Connections { target: ClipboardState; function onOpenChanged() { if (ClipboardState.open) { search.text = ""; search.focusInput(); } } }
                    }
                    Rectangle { width: 104; height: 32; radius: 16; anchors.verticalCenter: parent.verticalCenter; color: Theme.surfaceHigh
                        Label { anchors.centerIn: parent; text: "Clear all"; font.pixelSize: 13 }
                        TapHandler { onTapped: ClipboardHistory.wipe() } }
                }
                ListView {
                    id: view
                    anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; margins: 16; topMargin: 14 }
                    clip: true
                    spacing: 8
                    model: ScriptModel { values: ClipboardHistory.matching; objectProp: "id" }
                    delegate: Glass {
                        id: row
                        required property var modelData
                        width: view.width
                        height: modelData.isImage ? 132 : Math.min(96, Math.max(52, label.implicitHeight + 24))
                        radius: Theme.radius(20); tone: hover.hovered ? Theme.c("primaryContainer") : Theme.surface; glassLevel: 0.8
                        HoverHandler { id: hover }
                        TapHandler { onTapped: { ClipboardHistory.copy(row.modelData.id); ClipboardState.open = false; } }
                        Image {
                            visible: row.modelData.isImage
                            x: 12; y: 12; width: parent.width - 72; height: parent.height - 24
                            source: row.modelData.isImage ? "file://" + row.modelData.thumb + "?" + ClipboardHistory.thumbsReady : ""
                            fillMode: Image.PreserveAspectFit; horizontalAlignment: Image.AlignLeft; asynchronous: true; cache: false
                        }
                        Label {
                            id: label
                            visible: !row.modelData.isImage
                            x: 16; width: parent.width - 72; anchors.verticalCenter: parent.verticalCenter
                            text: row.modelData.text; maximumLineCount: 3; elide: Text.ElideRight; wrapMode: Text.Wrap; font.pixelSize: 14
                        }
                        Rectangle {
                            width: 30; height: 30; radius: 15; anchors { right: parent.right; rightMargin: 14; verticalCenter: parent.verticalCenter }
                            color: Qt.alpha(Theme.text, delHover.hovered ? 0.16 : 0.08)
                            Icon { anchors.centerIn: parent; text: "close"; size: 16 }
                            HoverHandler { id: delHover }
                            TapHandler { onTapped: ClipboardHistory.remove(row.modelData.id) }
                        }
                    }
                    Label { anchors.centerIn: parent; visible: ClipboardHistory.matching.length === 0; color: Theme.textDim; font.pixelSize: 15
                            text: ClipboardHistory.entries.length === 0 ? "Nothing copied yet." : "Nothing matches." }
                }
            }
        }
    }
}
