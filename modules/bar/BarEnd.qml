// The last group of the bar: tray, battery, notifications and quick settings. Wi-Fi, volume and brightness are not here:
// Wi-Fi is in quick settings, and volume and brightness are in the popup on the right edge of the screen.
import QtQuick
import qs.services

Grid {
    rows: Theme.barVertical ? -1 : 1; columns: Theme.barVertical ? 1 : -1
    horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    Tray { padding: 5 }
    BatteryIndicator {}
    NotifButton {}
    SettingsButton {}
}
