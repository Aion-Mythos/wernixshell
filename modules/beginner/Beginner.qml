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

    Variants {
        model: Quickshell.screens
        Taskbar {
            required property var modelData
            screen: modelData
        }
    }
}
