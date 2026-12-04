// The row of small cards under the clock: media, weather, battery, date and notifications, each switched on or off
// in Settings > Lock Screen. A card hides itself when it has nothing to show, and the row closes up around it.
// Designed at 1920 x 1080; LockSurface scales the whole row.
import QtQuick
import qs.config

Row {
    id: row
    property bool preview: false
    property date date: new Date()
    spacing: 16
    LockMedia { preview: row.preview }
    LockWeather { preview: row.preview }
    LockBattery { preview: row.preview }
    LockDate { date: row.date }
    LockNotifs { preview: row.preview }
}
