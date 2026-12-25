// The heading above a group (RowGroup) of rows, with an optional description under it.
//   SectionHeader { text: "Clock"; description: "How the desktop clock looks." }
import QtQuick
import qs.components
import qs.services

Item {
    id: header
    property string text
    property string description
    width: parent?.width ?? 400
    implicitHeight: 30 + title.implicitHeight + (desc.visible ? desc.implicitHeight + 4 : 0)
    height: implicitHeight

    Label {
        id: title
        x: 16; y: 24
        width: parent.width - 32
        text: header.text; elide: Text.ElideRight
        font.family: Theme.fontTitle; font.pixelSize: 18
    }
    Label {
        id: desc
        visible: header.description !== ""
        x: 16; y: title.y + title.implicitHeight + 4
        width: parent.width - 32
        text: header.description; wrapMode: Text.WordWrap
        color: Theme.textDim
    }
}
