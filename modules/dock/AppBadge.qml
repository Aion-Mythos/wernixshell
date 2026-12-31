// The unread count at the top right corner of an app icon. It grows with the icon but stays big enough to read; its ring
// keeps it apart from an icon of any colour. In Do Not Disturb it is grey, as the unread mark by the clock is.
import QtQuick
import qs.components
import qs.services
import "../../utils/Badges.js" as Logic

Rectangle {
    id: badge
    required property Item icon                 // the icon it sits on, a sibling
    property int count: 0
    property color ring: Theme.panel
    readonly property int tall: Math.max(14, Math.round(icon.height * 0.42))

    visible: count > 0
    // As far out as there is room: past the item's edge the dock would cut it off (the ring may go).
    x: Math.min(icon.x + icon.width - tall * 0.4 - 2 * border.width, parent.width - width) + border.width; y: Math.max(-border.width, icon.y - tall * 0.4 - border.width)
    height: tall + 2 * border.width; width: Math.max(height, number.implicitWidth + tall * 0.4 + 2 * border.width)
    radius: height / 2
    color: Notifs.dnd ? Theme.textDim : Theme.accent
    border { width: 2; color: Qt.alpha(badge.ring, 1) }
    Label {
        id: number
        anchors.centerIn: parent
        text: Logic.label(badge.count)
        font.pixelSize: badge.tall < 18 ? 11 : 12; font.weight: Font.Bold
        color: Notifs.dnd ? Theme.background : Theme.textOnAccent
    }
}
