// Bar button that toggles the launcher.
import qs.components
import qs.services

BarButton {
    padding: 4
    WernixMark { size: 24; ring: Theme.barText; core: Theme.barMark; spinning: LauncherState.open }
    onClicked: LauncherState.toggle()
}
