// Bar button that toggles the launcher.
import qs.components
import qs.services

BarButton {
    padding: 4
    WernixMark { size: 20; ring: LauncherState.open ? Theme.accent : Theme.text }
    onClicked: LauncherState.toggle()
}
