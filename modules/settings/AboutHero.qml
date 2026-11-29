// The top card of the About page: the shell's name, what it is, and small chips for its version and licence.
import QtQuick
import Quickshell.Widgets
import qs.components
import qs.services

Glass {
    id: hero
    property string version: ""
    property string tagline: "The desktop shell of Wernix OS"
    property var chips: []                 // short texts shown as pills along the bottom
    width: parent?.width ?? 400
    height: 168
    radius: Theme.radius(24)
    tone: Theme.surfaceHigh
    glassLevel: 0.9

    ClippingRectangle {                    // a soft accent glow in the corner, cut to the card's rounded shape
        anchors.fill: parent; radius: hero.radius; color: "transparent"
        Rectangle { x: parent.width - 160; y: -60; width: 220; height: 220; radius: 110; color: Theme.accent; opacity: 0.16 }
    }
    WernixMark { id: mark; x: 24; y: 22; size: 76 }        // the Wernix OS mark
    Column {
        anchors { left: mark.right; leftMargin: 18; right: parent.right; rightMargin: 24; verticalCenter: mark.verticalCenter }
        spacing: 4
        Label { text: "WERNIX SHELL"; font.family: Theme.fontPoster; font.pixelSize: 26; font.letterSpacing: 5; elide: Text.ElideRight; width: parent.width }
        Label { text: hero.tagline; color: Theme.textDim; font.pixelSize: 14 }
    }
    Row {
        anchors { left: parent.left; leftMargin: 24; bottom: parent.bottom; bottomMargin: 22 }
        spacing: 8
        Repeater {
            model: hero.chips
            Rectangle {
                required property string modelData
                height: 28; width: chip.implicitWidth + 24; radius: 14
                color: Qt.alpha(Theme.text, 0.10)
                border { width: 1; color: Qt.alpha(Theme.text, 0.10) }
                Label { id: chip; anchors.centerIn: parent; text: modelData; font.family: Theme.fontMono; font.pixelSize: 12 }
            }
        }
    }
}
