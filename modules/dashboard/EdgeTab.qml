// A tab that hangs from the top edge of the screen, with an icon in it.
import QtQuick
import qs.components
import qs.services

CutShape {
    id: tab
    property string icon
    property string tip                      // what a screen reader says
    property alias hovered: over.hovered
    signal clicked()
    width: 132
    bottomLeft: Math.min(height, 16); bottomRight: bottomLeft
    fill: over.hovered ? Qt.tint(Theme.accent, Qt.alpha(Theme.textOnAccent, 0.12)) : Theme.accent
    clip: true
    Accessible.role: Accessible.Button
    Accessible.name: tip
    Accessible.onPressAction: tab.clicked()
    Icon { visible: tab.height > 16; anchors.centerIn: parent; text: tab.icon; size: 20; color: Theme.textOnAccent }
    HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
    MouseArea { anchors.fill: parent; onClicked: tab.clicked() }
}
