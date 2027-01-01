// The last group of the bar, what needs you: the song (off by default), the recording button (only while recording),
// tray, USB drives (only while one is in), your phone (only while it is in reach), the wallpaper switcher, processor and memory (off by default), a key while a VPN is on, battery, and the
// bell. Wi-Fi, volume and brightness are in quick settings, behind the right corners of the screen; volume and brightness also in the bar that slides out of the opposite edge.
import QtQuick
import qs.components
import qs.services

Grid {
    rows: Theme.barVertical ? -1 : 1; columns: Theme.barVertical ? 1 : -1
    horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    spacing: 4
    NowPlaying {}
    RecordButton {}
    Item {      // the apps' own icons are mostly white, so on the rail they get a dark block
        visible: tray.visible
        width: tray.width + (Theme.barVertical ? 10 : 12); height: tray.height + (Theme.barVertical ? 12 : 10)
        CutShape { visible: Theme.rail; anchors.fill: parent; fill: Theme.barMark; topLeft: 6; topRight: 6; bottomLeft: 6; bottomRight: 6 }
        Tray { id: tray; anchors.centerIn: parent }
    }
    DriveButton {}
    PhoneButton {}
    WallpaperButton {}
    StatsButton {}
    VpnButton {}
    BatteryIndicator {}
    PanelButton {}
}
