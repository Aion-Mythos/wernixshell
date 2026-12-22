// Bar button that opens quick settings; "All settings" is inside.
import qs.components
import qs.services

BarButton {
    id: button
    Icon { text: "tune"; color: PopoutState.current === "quick" ? Theme.accent : Theme.text }
    onClicked: PopoutState.toggle("quick", button)
}
