// The session menu: lock, sleep, log out, restart and shut down as big glass tiles. The ones that end your session
// (log out, restart, shut down) need a second press to confirm, so a stray click can't close everything.
//   qs -c wernixshell ipc call session toggle      or      hl.bind("SUPER + SHIFT + E", hl.dsp.global("wernixshell:session"))
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.components
import qs.config
import qs.services

Scope {
    id: session
    property string armed: ""                           // the action waiting for its confirming second press

    readonly property var actions: [
        { id: "lock", icon: "lock", label: "Lock", confirm: false, cmd: ["qs", "-c", "wernixshell", "ipc", "call", "lock", "lock"], tone: "secondaryContainer", ink: "onSecondaryContainer" },
        { id: "sleep", icon: "bedtime", label: "Sleep", confirm: false, cmd: ["systemctl", "suspend"], tone: "secondaryContainer", ink: "onSecondaryContainer" },
        { id: "logout", icon: "logout", label: "Log out", confirm: true, cmd: ["sh", "-c", 'loginctl terminate-session "$XDG_SESSION_ID"'], tone: "tertiaryContainer", ink: "onTertiaryContainer" },
        { id: "reboot", icon: "restart_alt", label: "Restart", confirm: true, cmd: ["systemctl", "reboot"], tone: "primaryContainer", ink: "onPrimaryContainer" },
        { id: "poweroff", icon: "power_settings_new", label: "Shut down", confirm: true, cmd: ["systemctl", "poweroff"], tone: "error", ink: "" }
    ]
    function press(a) {
        if (a.confirm && armed !== a.id) { armed = a.id; confirmTimer.restart(); return; }
        SessionState.open = false;
        Quickshell.execDetached(a.cmd);
    }
    Timer { id: confirmTimer; interval: 4000; onTriggered: session.armed = "" }
    Connections { target: SessionState; function onOpenChanged() { session.armed = ""; } }

    GlobalShortcut { appid: "wernixshell"; name: "session"; description: "Open the session menu"; onPressed: SessionState.toggle() }
    IpcHandler { target: "session"; function toggle(): void { SessionState.toggle(); } }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            visible: (SessionState.open || row.opacity > 0) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-launcher"
            WlrLayershell.keyboardFocus: SessionState.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.background, 0.6); opacity: SessionState.open ? 1 : 0
                        Behavior on opacity { NumberAnimation { duration: Theme.dur(180) } } }
            MouseArea { anchors.fill: parent; enabled: SessionState.open; onClicked: SessionState.open = false }
            Shortcut { sequence: "Escape"; enabled: SessionState.open; onActivated: SessionState.open = false }

            Row {
                id: row
                anchors.centerIn: parent
                spacing: 16
                opacity: SessionState.open ? 1 : 0
                Behavior on opacity { NumberAnimation { duration: Theme.dur(160) } }
                Repeater {
                    model: session.actions
                    Glass {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool armedNow: session.armed === modelData.id
                        readonly property color ink: modelData.ink === "" ? Theme.c("onError") : Theme.c(modelData.ink)
                        width: 150; height: 190
                        radius: Theme.radius(38)
                        tone: modelData.tone === "error" ? Theme.error : Theme.c(modelData.tone)
                        glassLevel: armedNow ? 1 : 0.82
                        scale: hover.hovered ? 1.05 : 1
                        Behavior on scale { NumberAnimation { duration: Theme.dur(120); easing.type: Easing.OutCubic } }
                        // The tiles rise into place one after another.
                        y: SessionState.open ? 0 : 24
                        Behavior on y { NumberAnimation { duration: Theme.dur(260 + index * 40); easing.type: Easing.OutCubic } }
                        HoverHandler { id: hover }
                        TapHandler { onTapped: session.press(tile.modelData) }
                        Column {
                            anchors.centerIn: parent; spacing: 14
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; text: tile.modelData.icon; size: 54; color: tile.ink }
                            Label { anchors.horizontalCenter: parent.horizontalCenter; text: tile.armedNow ? "Press again" : tile.modelData.label
                                    color: tile.ink; font.family: Theme.fontHeading; font.weight: Font.DemiBold; font.pixelSize: 17 }
                        }
                    }
                }
            }
        }
    }
}
