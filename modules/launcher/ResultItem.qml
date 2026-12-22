// One result in list view: icon, name, short description. A star marks favourites.
// `selected` is driven by the list, `item` is the result data.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: row
    required property var item
    property bool selected: false
    signal activated()
    signal hovered()
    signal contextRequested(real x, real y)

    height: 52
    radius: Theme.radius(10)
    color: selected ? Qt.alpha(Theme.text, 0.09) : "transparent"          // the selected one is a soft neutral wash, like Settings rows
    Behavior on color { ColorAnimation { duration: Theme.dur(90) } }
    Rectangle {      // the accent mark of the selected row, like the Settings sidebar
        x: 2; anchors.verticalCenter: parent.verticalCenter
        width: 3; height: row.selected ? 20 : 0; radius: 1.5
        color: Theme.accent
        Behavior on height { NumberAnimation { duration: Theme.dur(140); easing.type: Easing.OutCubic } }
    }

    Row {
        anchors { fill: parent; leftMargin: 14; rightMargin: 12 }
        spacing: 12

        AppIcon {
            anchors.verticalCenter: parent.verticalCenter
            size: 32
            iconName: row.item.iconName ?? ""; glyph: row.item.glyph ?? ""; label: row.item.name
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 32 - 12 - 24
            Label { text: row.item.name; width: parent.width; elide: Text.ElideRight; font.pixelSize: 14 }
            Label { text: row.item.sub; width: parent.width; elide: Text.ElideRight
                    color: Theme.textDim; font.pixelSize: 11; visible: text !== "" }
        }
        Icon {
            anchors.verticalCenter: parent.verticalCenter
            visible: row.item.entry ? Apps.isFavourite(row.item.entry.id) : false
            text: "star"; size: 16; color: Theme.accent
        }
    }

    // hoverEnabled makes onEntered fire, so the list can move the highlight to the row under the mouse.
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onEntered: row.hovered()
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                const p = row.mapToItem(null, mouse.x, mouse.y);   // null = the window, so the panel can place its menu
                row.contextRequested(p.x, p.y);
            } else row.activated();
        }
    }
}
