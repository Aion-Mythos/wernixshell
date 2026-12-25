// The first group of the bar, where you are: launcher, workspaces and the window title (off by default). It keeps
// within `room`: the workspaces show fewer icons, and the title gets what they leave.
import QtQuick
import qs.services

Grid {
    id: start
    property int room: 500
    rows: Theme.barVertical ? -1 : 1; columns: Theme.barVertical ? 1 : -1
    horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    LauncherButton { id: launcher }
    Workspaces { id: spaces; padding: 6; room: start.room - launcher.width - padding * 2 }
    WindowTitle { room: start.room - launcher.width - spaces.width }
}
