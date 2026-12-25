// One switch in the control panel: a hexagon with an icon, filled with the accent while on. Its name stands in it. With
// `wide: true` the name stands beside it, large, over a second line that says more (the network, the device), and a click there
// folds its menu open or shut.
import QtQuick
import qs.components
import qs.services

Item {
    id: tile
    property string icon
    property string text
    property string detail
    property bool wide: false
    property bool active: false
    property real size: 100                  // the height of the hexagon
    property bool unfolded: false            // its menu is open: the chevron points up
    signal clicked()
    signal opened()

    function focusName() { more.forceActiveFocus(); }
    implicitWidth: hex.width; implicitHeight: size

    HexButton {
        id: hex
        size: tile.size; tip: tile.text
        base: tile.active ? Theme.accent : Theme.surfaceHigh; ink: tile.active ? Theme.textOnAccent : Theme.text
        Accessible.role: Accessible.CheckBox
        Accessible.checked: tile.active
        onClicked: tile.clicked()
        Icon { anchors.horizontalCenter: parent.horizontalCenter; text: tile.icon; size: Math.round(tile.size * (tile.wide ? 0.38 : 0.25)); color: hex.ink }
        Label { visible: !tile.wide; width: parent.width - 14; anchors.horizontalCenter: parent.horizontalCenter
                horizontalAlignment: Text.AlignHCenter; wrapMode: Text.WordWrap; lineHeight: 1
                text: tile.text; font.pixelSize: tile.size < 95 ? 11 : 12; font.weight: Font.Medium; color: hex.ink }
    }
    Item {
        visible: tile.wide
        anchors { left: hex.right; leftMargin: 6; right: parent.right; verticalCenter: parent.verticalCenter }
        height: 56
        Rectangle { anchors.fill: parent; radius: Theme.radius(10); color: Qt.alpha(Theme.text, more.pressed ? 0.12 : more.containsMouse || tile.unfolded ? 0.06 : 0)
                    border { width: more.activeFocus ? 2 : 0; color: Theme.text } }
        Column {
            x: 10; width: parent.width - 44
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Label { width: parent.width; elide: Text.ElideRight; text: tile.text; font.pixelSize: 18; font.weight: Font.DemiBold }
            Label { width: parent.width; elide: Text.ElideRight; text: tile.detail; textFormat: Text.PlainText; color: Theme.textDim }
        }
        Icon { anchors { right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter } text: "expand_more"; size: 24; color: Theme.textDim
               rotation: tile.unfolded ? 180 : 0
               Behavior on rotation { NumberAnimation { duration: Theme.dur(160) } } }
        MouseArea {
            id: more
            anchors.fill: parent
            hoverEnabled: true
            activeFocusOnTab: true
            Accessible.role: Accessible.Button
            Accessible.name: tile.text + ", " + tile.detail
            Keys.onReturnPressed: tile.opened()
            Keys.onEnterPressed: tile.opened()
            Keys.onSpacePressed: tile.opened()
            onClicked: tile.opened()
        }
    }
}
