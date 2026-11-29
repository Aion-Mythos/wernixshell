// Bar button that toggles the launcher.
import QtQuick
import qs.components
import qs.services

Pill {
    padding: 6
    WernixMark { size: 20; ring: LauncherState.open ? Theme.accent : Theme.text; }
    onClicked: LauncherState.toggle()
}
