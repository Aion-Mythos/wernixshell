// A small button: an icon, a text, or both. `quiet` leaves out the background until you point at it. Tab focuses it, Enter
// and Space press it. Give `tip` when there is only an icon: it is what a screen reader says.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: button
    property string icon
    property string text
    property string tip: text
    property bool quiet: false
    property color ink: Theme.text           // the background is a tint of it, so it works on any block
    signal clicked()

    implicitWidth: text === "" ? implicitHeight : row.implicitWidth + 24
    implicitHeight: 32
    radius: Theme.radius(8)
    color: Qt.alpha(ink, (quiet ? 0 : 0.12) + (press.pressed ? 0.16 : press.containsMouse ? 0.08 : 0))
    border { width: activeFocus ? 2 : 0; color: ink }
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: tip
    Keys.onReturnPressed: button.clicked()
    Keys.onEnterPressed: button.clicked()
    Keys.onSpacePressed: button.clicked()

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Icon { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: button.icon; size: button.text === "" ? Math.round(button.implicitHeight / 2) + (button.implicitHeight > 32 ? 4 : 0) : 20; color: button.ink }
        Label { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; width: Math.min(implicitWidth, 220); elide: Text.ElideRight
                text: button.text; textFormat: Text.PlainText; font.weight: Font.Medium; color: button.ink }
    }
    MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; onClicked: button.clicked() }
}
