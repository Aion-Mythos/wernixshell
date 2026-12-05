// The text block of a row: a title and, under it, a dim one-line subtitle. When the row's setting differs from its
// default (`resettable`), a quiet reset arrow sits after the title; clicking it emits `reset()`.
import QtQuick
import qs.components
import qs.services

Column {
    id: rt
    property string title
    property string subtext
    property bool resettable: false
    signal reset()
    spacing: 2
    Item {
        width: parent.width; height: titleLabel.implicitHeight
        Label { id: titleLabel; anchors.verticalCenter: parent.verticalCenter; text: rt.title
                width: Math.min(implicitWidth, parent.width - (rt.resettable ? 32 : 0)); elide: Text.ElideRight; font.pixelSize: 14 }
        ResetButton {
            visible: rt.resettable
            x: titleLabel.width + 6; anchors.verticalCenter: parent.verticalCenter
            onReset: rt.reset()
        }
    }
    Label { visible: rt.subtext !== ""; text: rt.subtext; width: parent.width; elide: Text.ElideRight
            color: Theme.textDim; font.pixelSize: 12 }
}
