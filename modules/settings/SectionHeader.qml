// The small dim heading above a group (RowGroup) of rows, with an optional one-line description under it.
//   SectionHeader { text: "Clock"; description: "How the desktop clock looks." }
import QtQuick
import qs.components
import qs.services

Item {
    id: header
    property string text
    property string description
    width: parent?.width ?? 400
    implicitHeight: 28 + title.implicitHeight + (desc.visible ? desc.implicitHeight + 2 : 0)
    height: implicitHeight

    Label {
        id: title
        x: 4; y: 22
        width: parent.width - 8
        text: header.text; elide: Text.ElideRight
        color: Theme.textDim; font.pixelSize: 13; font.weight: Font.DemiBold
    }
    Label {
        id: desc
        visible: header.description !== ""
        x: 4; y: title.y + title.implicitHeight + 2
        width: parent.width - 8
        text: header.description; wrapMode: Text.WordWrap
        color: Theme.textDim; font.pixelSize: 12; opacity: 0.85
    }
}
