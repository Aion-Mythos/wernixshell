// Bar button that opens the Settings window.
import QtQuick
import qs.components
import qs.services

Pill {
    Icon { text: "tune"; color: Theme.textOnAccent }
    id: pill
    color: Theme.accent                               // a solid accent button, like the time tile on the dashboard
    padding: 6
    onClicked: PopoutState.toggle("quick", pill)          // quick settings; "All settings" is inside
}
