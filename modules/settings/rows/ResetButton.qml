// A small, quiet "reset to default" arrow. Rows show it only while their value differs from the default; it dims
// until the pointer or the keyboard is on it. Emits `reset()`.
import QtQuick
import qs.components
import qs.modules.settings
import qs.services

Item {
    id: button
    signal reset()
    width: 24; height: 24
    activeFocusOnTab: true
    Keys.onReturnPressed: button.reset()
    Keys.onSpacePressed: button.reset()

    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.text, hover.hovered ? 0.10 : 0)
        Behavior on color { ColorAnimation { duration: Theme.dur(120); easing.type: Theme.ease } }
    }
    Icon {
        anchors.centerIn: parent; text: "restart_alt"; size: 16
        color: hover.hovered || button.activeFocus ? Theme.text : Theme.textDim
        opacity: hover.hovered || button.activeFocus ? 1 : 0.7
    }
    FocusRing { active: button.activeFocus; inset: 0 }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: button.reset() }
}
