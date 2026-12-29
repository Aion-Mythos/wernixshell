// One band of the power menu: an icon over one large word. The chosen one is a solid block; holding it fills it red.
import QtQuick
import qs.components
import qs.services

CutShape {
    id: band
    property string icon
    property string label
    property bool chosen: false
    property alias keyDown: hold.keyDown
    property bool live: true                 // false while the menu closes: that cancels a hold
    property bool mirrored: false            // the drawer comes from the right: the cuts go to the left
    property real farTop: 0                  // the drawer's own cut corners
    property real farBottom: 0
    readonly property color ink: hold.progress > 0.25 ? Theme.c("onError") : chosen ? Theme.textOnAccent : Theme.text
    signal pointed(point where)          // where the pointer is, in the window
    signal confirmed()

    fill: chosen ? Theme.accent : Theme.panel
    topRight: mirrored ? 0 : farTop; bottomRight: mirrored ? 0 : farBottom
    topLeft: mirrored ? farTop : 0; bottomLeft: mirrored ? farBottom : 0
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.onPressAction: band.confirmed()

    HoldFill {
        id: hold
        fill: Theme.error
        held: band.live && hit.pressed && hit.containsMouse
        topLeft: band.topLeft; topRight: band.topRight; bottomRight: band.bottomRight; bottomLeft: band.bottomLeft
        onDone: band.confirmed()
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        x: 32; width: parent.width - 64
        spacing: 10
        Icon { text: band.icon; size: 36; color: band.ink }
        Label { width: parent.width; elide: Text.ElideRight; text: band.label
                font.family: Theme.fontTitle; font.pixelSize: 44; color: band.ink }
        Label { visible: band.chosen || hold.down; text: hold.down ? "Keep holding" : "Hold to " + band.label.toLowerCase(); font.pixelSize: 15; color: band.ink }
    }
    MouseArea { id: hit; anchors.fill: parent; hoverEnabled: true; onPositionChanged: e => band.pointed(mapToItem(null, e.x, e.y)) }
}
