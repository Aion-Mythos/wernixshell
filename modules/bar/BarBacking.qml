// The one background behind the whole bar, for the pill, floating and straight styles, on any screen edge.
import QtQuick
import qs.config
import qs.services

Item {
    id: backing
    readonly property string style: Settings.bar.style
    readonly property int along: ({ pill: 6, floating: 14 })[style] ?? 0         // gap at the two ends
    readonly property int across: ({ pill: 2, floating: 3 })[style] ?? 0         // gap at the long sides

    Rectangle {
        id: body
        anchors {
            fill: parent
            leftMargin: Theme.barVertical ? backing.across : backing.along; rightMargin: anchors.leftMargin
            topMargin: Theme.barVertical ? backing.along : backing.across; bottomMargin: anchors.topMargin
        }
        radius: backing.style === "pill" ? Math.min(width, height) / 2 : backing.style === "floating" ? Theme.radius(10) : 0
        color: Theme.panel
        border { width: backing.style === "straight" ? 0 : Theme.borderWidth; color: Theme.outline }
    }
    Rectangle {      // straight: a line on the side that faces the desktop
        visible: backing.style === "straight"
        width: Theme.barVertical ? Theme.borderWidth : parent.width
        height: Theme.barVertical ? parent.height : Theme.borderWidth
        x: Theme.barPosition === "left" ? parent.width - width : 0
        y: Theme.barVertical || Theme.barAtBottom ? 0 : parent.height - height
        color: Theme.outline
    }
}
