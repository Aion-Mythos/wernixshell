// One app in grid view: big icon with the name under it. A star marks favourites.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: tile
    required property var item          // a launcher result: { name, iconName, glyph, entry, ... }
    property bool selected: false
    signal activated()
    signal hovered()
    signal contextRequested(real x, real y)

    height: 104
    radius: Theme.radius(14)
    color: selected ? Qt.alpha(Theme.text, 0.09) : "transparent"          // the selected one is a soft neutral wash, like Settings rows
    Behavior on color { ColorAnimation { duration: Theme.dur(90) } }

    Column {
        anchors.centerIn: parent
        spacing: 6
        AppIcon { anchors.horizontalCenter: parent.horizontalCenter; size: 48; iconName: tile.item.iconName ?? ""; glyph: tile.item.glyph ?? ""; label: tile.item.name }
        Label {
            width: tile.width - 12
            text: tile.item.name
            horizontalAlignment: Text.AlignHCenter
            elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.Wrap
            font.pixelSize: 12
        }
    }
    Icon {
        visible: tile.item.entry ? Apps.isFavourite(tile.item.entry.id) : false
        anchors { top: parent.top; right: parent.right; margins: 6 }
        text: "star"; size: 14; color: Theme.accent
    }

    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: tile.hovered()
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                const p = tile.mapToItem(null, mouse.x, mouse.y);   // null = the window, so the panel can place its menu
                tile.contextRequested(p.x, p.y);
            } else tile.activated();
        }
    }
}
