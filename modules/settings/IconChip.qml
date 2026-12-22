// A button with an icon and a short label, for the actions at the top of a page. `accent: true` is the primary
// action of the view (use it once). Tab focuses it, Enter and Space press it.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: chip
    property string icon
    property string text
    property bool accent: false
    signal clicked()
    height: 34; width: row.width + 28; radius: Theme.radius(8)
    color: accent ? Theme.accent : Theme.surfaceHigh
    border { width: accent ? 0 : 1; color: Theme.outline }
    activeFocusOnTab: true
    Keys.onReturnPressed: chip.clicked()
    Keys.onSpacePressed: chip.clicked()
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Icon { anchors.verticalCenter: parent.verticalCenter; text: chip.icon; size: 18; color: chip.accent ? Theme.textOnAccent : Theme.text }
        Label { anchors.verticalCenter: parent.verticalCenter; text: chip.text; color: chip.accent ? Theme.textOnAccent : Theme.text; font.pixelSize: 13; font.weight: Font.Medium }
    }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: Qt.alpha(chip.accent ? Theme.textOnAccent : Theme.text, tap.pressed ? 0.16 : hover.hovered ? 0.08 : 0)
                Behavior on color { ColorAnimation { duration: Theme.dur(100) } } }
    FocusRing { active: chip.activeFocus; inset: -3; radius: chip.radius + 3 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: chip.clicked() }
}
