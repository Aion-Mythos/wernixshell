// A button for rows and bars. kind: "normal" (neutral), "primary" (the accent: one per view) or "destructive"
// (error-coloured text). Tab focuses it, Enter and Space press it.
import QtQuick
import qs.components
import qs.services

Rectangle {
    id: button
    property string text
    property string icon
    property string kind: "normal"
    property bool enabledLook: true
    signal clicked()

    readonly property bool primary: kind === "primary"
    readonly property color ink: primary ? Theme.textOnAccent : kind === "destructive" ? Theme.error : Theme.text
    implicitHeight: 32
    implicitWidth: content.implicitWidth + 28
    radius: Theme.radius(8)
    color: primary ? Theme.accent : Theme.surfaceHigh
    border { width: primary ? 0 : 1; color: Theme.outline }
    opacity: enabledLook ? 1 : 0.5
    activeFocusOnTab: true
    Keys.onReturnPressed: button.clicked()
    Keys.onSpacePressed: button.clicked()

    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6
        Icon { visible: button.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: button.icon; size: 18; color: button.ink }
        Label { anchors.verticalCenter: parent.verticalCenter; text: button.text; color: button.ink; font.pixelSize: 13; font.weight: Font.Medium }
    }
    Rectangle {      // hover and press wash
        anchors.fill: parent; radius: parent.radius
        color: Qt.alpha(button.primary ? Theme.textOnAccent : Theme.text, tap.pressed ? 0.16 : hover.hovered ? 0.08 : 0)
        Behavior on color { ColorAnimation { duration: Theme.dur(100) } }
    }
    FocusRing { active: button.activeFocus; inset: -3; radius: button.radius + 3 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: button.clicked() }
}
