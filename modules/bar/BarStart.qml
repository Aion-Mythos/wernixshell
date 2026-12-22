// The first group of the bar: launcher, wallpaper and workspaces.
import QtQuick
import qs.services

Grid {
    rows: Theme.barVertical ? -1 : 1; columns: Theme.barVertical ? 1 : -1
    horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    LauncherButton {}
    WallpaperButton {}
    Workspaces { padding: 6 }
}
