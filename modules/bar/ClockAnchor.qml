// Put inside a bar clock: click it, or rest the cursor on it, to open the dashboard. It also tells the dashboard which
// clock to grow out of, and hides that clock while the big one stands in for it.
import QtQuick
import Quickshell
import qs.services

MouseArea {
    id: anchor
    required property Item clock
    readonly property string screenName: QsWindow.window?.screen?.name ?? ""
    anchors { fill: parent; margins: -6 }
    hoverEnabled: true
    onContainsMouseChanged: DashboardState.zoneHover(containsMouse)
    onClicked: DashboardState.toggle()
    onScreenNameChanged: if (screenName !== "") DashboardState.clocks[screenName] = clock
    Component.onDestruction: if (DashboardState.clocks[screenName] === clock) delete DashboardState.clocks[screenName]
    Binding { target: anchor.clock; property: "opacity"; value: DashboardState.grownOn !== "" && DashboardState.grownOn === anchor.screenName ? 0 : 1 }
}
