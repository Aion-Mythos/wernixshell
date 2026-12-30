// The top block of the About page, solid accent: the Wernix mark, the shell's name, what it is, and small blocks for its
// version and licence.
import QtQuick
import qs.components
import qs.services

Item {
    id: hero
    property string version: ""
    property string tagline: "A desktop shell for Hyprland on Arch Linux"
    property var chips: []                 // short texts shown as blocks along the bottom
    width: parent?.width ?? 400
    height: 172

    CutShape { anchors.fill: parent; topRight: 48; bottomLeft: 48; fill: Theme.accent }
    WernixMark { id: mark; x: 28; y: 24; size: 80; ring: Theme.textOnAccent; core: Theme.textOnAccent }
    Column {
        anchors { left: mark.right; leftMargin: 20; right: parent.right; rightMargin: 56; verticalCenter: mark.verticalCenter }
        spacing: 2
        Label { text: "Wernix Shell"; font.family: Theme.fontTitle; font.pixelSize: 44; color: Theme.textOnAccent; elide: Text.ElideRight; width: parent.width }
        Label { text: hero.tagline; color: Theme.textOnAccent; width: parent.width; elide: Text.ElideRight }
    }
    Row {
        anchors { left: parent.left; leftMargin: 56; bottom: parent.bottom; bottomMargin: 18 }
        spacing: 8
        Repeater {
            model: hero.chips
            Rectangle {
                required property string modelData
                height: 26; width: chip.implicitWidth + 20
                color: Qt.alpha(Theme.textOnAccent, 0.16)
                Label { id: chip; anchors.centerIn: parent; text: modelData; font.pixelSize: 12; color: Theme.textOnAccent }
            }
        }
    }
}
