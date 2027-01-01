// One choice in the capture menu: a big block with the icon beside the name. The one with the keyboard focus is solid
// accent; with `solid: false` it gets an accent line instead, for a choice that holds something else (the sound switch).
import QtQuick
import qs.components
import qs.services

CutShape {
    id: choice
    property string icon
    property string text
    property bool solid: true
    property bool usable: !Capture.busy
    signal chosen()
    readonly property color ink: activeFocus && solid ? Theme.textOnAccent : Theme.text

    // Nothing to choose while a capture is under way, or in a menu that is already closing.
    function press() { if (Capture.open && usable) chosen(); }

    height: 72
    topRight: 18
    fill: activeFocus && solid ? Theme.accent : usable && hover.hovered ? Theme.surfaceTop : Theme.surfaceHigh
    line: activeFocus && !solid ? Theme.accent : "transparent"
    lineWidth: 2
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: text
    Accessible.onPressAction: press()
    Keys.onReturnPressed: press()
    Keys.onEnterPressed: press()
    Keys.onSpacePressed: press()

    Row {
        anchors.centerIn: parent
        spacing: 12
        Icon { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: choice.icon; size: choice.height > 80 ? 36 : 24; color: choice.ink }
        Label { anchors.verticalCenter: parent.verticalCenter; visible: text !== ""; text: choice.text; color: choice.ink; font.family: Theme.fontTitle; font.pixelSize: choice.height > 80 ? 22 : 18 }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: choice.press() }
}
