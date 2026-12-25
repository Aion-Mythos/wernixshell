// One band of the power menu: an icon over one large word. The chosen one is a solid block, red while it waits for the
// second press.
import QtQuick
import qs.components
import qs.services

CutShape {
    id: band
    property string icon
    property string label
    property bool chosen: false
    property bool armed: false
    property bool mirrored: false            // the drawer comes from the right: the cuts go to the left
    property real farTop: 0                  // the drawer's own cut corners
    property real farBottom: 0
    readonly property color ink: armed ? Theme.c("onError") : chosen ? Theme.textOnAccent : Theme.text
    signal pointed(point where)          // where the pointer is, in the window
    signal pressed()

    fill: armed ? Theme.error : chosen ? Theme.accent : Theme.panel
    topRight: mirrored ? 0 : farTop; bottomRight: mirrored ? 0 : farBottom
    topLeft: mirrored ? farTop : 0; bottomLeft: mirrored ? farBottom : 0
    Accessible.role: Accessible.Button
    Accessible.name: armed ? label + ", press again" : label

    Column {
        anchors.verticalCenter: parent.verticalCenter
        x: 32; width: parent.width - 64
        spacing: 10
        Icon { text: band.icon; size: 36; color: band.ink }
        Label { width: parent.width; elide: Text.ElideRight; text: band.armed ? "Press again" : band.label
                font.family: Theme.fontTitle; font.pixelSize: 44; color: band.ink }
        Label { visible: band.armed; text: "to " + band.label.toLowerCase(); font.pixelSize: 15; color: band.ink }
    }
    MouseArea { anchors.fill: parent; hoverEnabled: true; onPositionChanged: e => band.pointed(mapToItem(null, e.x, e.y)); onClicked: band.pressed() }
}
