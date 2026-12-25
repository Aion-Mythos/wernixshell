// The middle of the bar: the clock, and beside it what is next (only when something is).
import QtQuick
import qs.services

Grid {
    property alias room: next.room
    rows: Theme.barVertical ? -1 : 1; columns: Theme.barVertical ? 1 : -1
    horizontalItemAlignment: Grid.AlignHCenter; verticalItemAlignment: Grid.AlignVCenter
    spacing: 8
    Clock {}
    NextButton { id: next }
}
