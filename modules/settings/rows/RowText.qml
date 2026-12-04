// The text block of a row: a title and, under it, a dim one-line explanation. When the row's setting has been changed
// from its default (`resettable`), a small "reset" arrow sits after the title; clicking it emits `reset()`.
import QtQuick
import qs.components
import qs.services

Column {
    id: rt
    property string title
    property string subtext
    property bool resettable: false
    signal reset()
    spacing: 1
    Item {
        width: parent.width; height: titleLabel.implicitHeight
        Label { id: titleLabel; text: rt.title; width: Math.min(implicitWidth, parent.width - (rt.resettable ? 28 : 0)); elide: Text.ElideRight; font.pixelSize: 14 }
        Rectangle {
            visible: rt.resettable
            x: titleLabel.width + 6; anchors.verticalCenter: titleLabel.verticalCenter
            width: 22; height: 22; radius: 11
            color: Qt.alpha(Theme.text, resetHover.hovered ? 0.14 : 0)
            Icon { anchors.centerIn: parent; text: "restart_alt"; size: 16; color: resetHover.hovered ? Theme.accent : Theme.textDim }
            HoverHandler { id: resetHover }
            TapHandler { onTapped: rt.reset() }
        }
    }
    Label { visible: rt.subtext !== ""; text: rt.subtext; width: parent.width; elide: Text.ElideRight
            color: Theme.textDim; font.pixelSize: 12 }
}
