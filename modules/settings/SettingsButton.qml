// A button for rows and bars: a flat block with one cut corner. kind: "normal", "primary" (solid accent: one per view)
// or "destructive" (error-coloured text). Tab focuses it, Enter and Space press it.
import QtQuick
import qs.components
import qs.services

Item {
    id: button
    property string text
    property string icon
    property string kind: "normal"
    property bool enabledLook: true
    signal clicked()

    readonly property bool primary: kind === "primary"
    readonly property color ink: primary ? Theme.textOnAccent : kind === "destructive" ? Theme.error : Theme.text
    implicitHeight: 34
    implicitWidth: content.implicitWidth + 32
    opacity: enabledLook ? 1 : 0.5
    activeFocusOnTab: true
    Keys.onReturnPressed: button.clicked()
    Keys.onSpacePressed: button.clicked()

    CutShape { anchors.fill: parent; bottomRight: 12; fill: button.primary ? Theme.accent : Theme.surfaceTop }
    CutShape {      // hover and press wash
        anchors.fill: parent; bottomRight: 12
        fill: Qt.alpha(button.ink, tap.pressed ? 0.18 : hover.hovered ? 0.10 : 0)
    }
    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6
        Icon { visible: button.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: button.icon; size: 18; color: button.ink }
        Label { anchors.verticalCenter: parent.verticalCenter; text: button.text; color: button.ink; font.weight: Font.DemiBold }
    }
    FocusRing { active: button.activeFocus; inset: -3 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; onTapped: button.clicked() }
}
