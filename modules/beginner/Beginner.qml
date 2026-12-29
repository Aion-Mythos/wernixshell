// Everything only the Beginner Friendly layout has. shell.qml loads this file by path while that layout is chosen.
import QtQuick
import Quickshell
import qs.modules.beginner
import qs.services

Scope {
    StartMenu {}
    SettingsHome {}
    QuickFlyout {}
    NotificationsFlyout {}

    // Only one of the three is open at a time.
    Connections { target: LauncherState; function onOpenChanged() { if (LauncherState.open) { Notifs.panelOpen = false; BeginnerState.notificationsOpen = false; } } }
    Connections { target: Notifs; function onPanelOpenChanged() { if (Notifs.panelOpen) { LauncherState.open = false; BeginnerState.notificationsOpen = false; } } }
    Connections { target: BeginnerState; function onNotificationsOpenChanged() { if (BeginnerState.notificationsOpen) { LauncherState.open = false; Notifs.panelOpen = false; } } }
    Variants {
        model: Quickshell.screens
        Taskbar {
            required property var modelData
            screen: modelData
        }
    }
}
