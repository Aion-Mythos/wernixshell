// A button for rows and bars: a flat block with one cut corner. kind: "normal", "primary" (solid accent: one per view)
// or "destructive" (error-coloured text). Tab focuses it, Enter and Space press it. With `hold` they, and the pointer, have to
// be held.
import QtQuick
import qs.components
import qs.services

Item {
    id: button
    property string text
    property string icon
    property string kind: "normal"
    property bool enabledLook: true
    property bool hold: false
    signal clicked()

    readonly property bool primary: kind === "primary"
    readonly property color ink: primary ? Theme.textOnAccent : kind === "destructive" ? Theme.error : Theme.text
    implicitHeight: 34
    implicitWidth: content.implicitWidth + 32
    opacity: enabledLook ? 1 : 0.5
    activeFocusOnTab: true
    Keys.onReturnPressed: e => { if (hold) e.accepted = false; else button.clicked(); }
    Keys.onSpacePressed: e => { if (hold) e.accepted = false; else button.clicked(); }
    Keys.onPressed: e => { if (hold && holding.key(e, true)) e.accepted = true; }
    Keys.onReleased: e => { if (hold && holding.key(e, false)) e.accepted = true; }
    onActiveFocusChanged: if (!activeFocus) holding.keyDown = false
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: button.clicked()

    CutShape { anchors.fill: parent; bottomRight: 12; fill: button.primary ? Theme.accent : Theme.surfaceTop }
    CutShape {      // hover and press wash
        anchors.fill: parent; bottomRight: 12
        fill: Qt.alpha(button.ink, tap.pressed ? 0.18 : hover.hovered ? 0.10 : 0)
    }
    HoldFill { id: holding; fill: Qt.alpha(Theme.error, 0.45); bottomRight: 12; held: button.hold && tap.pressed; onDone: button.clicked() }
    Row {
        id: content
        anchors.centerIn: parent
        spacing: 6
        Icon { visible: button.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: button.icon; size: 18; color: button.ink }
        Label { anchors.verticalCenter: parent.verticalCenter; text: button.text; color: button.ink; font.weight: Font.DemiBold }
    }
    FocusRing { active: button.activeFocus; inset: -3 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { id: tap; gesturePolicy: button.hold ? TapHandler.ReleaseWithinBounds : TapHandler.DragThreshold; onTapped: if (!button.hold) button.clicked() }
}
