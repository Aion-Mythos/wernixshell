// Everything only the Beginner Friendly layout has. shell.qml loads this file by path while that layout is chosen.
import QtQuick
import Quickshell
import qs.modules.beginner

Scope {
    StartMenu {}
    Variants {
        model: Quickshell.screens
        Taskbar {
            required property var modelData
            screen: modelData
        }
    }
}
