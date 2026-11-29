// The text block of a row: a title and, under it, a dim one-line explanation.
import QtQuick
import qs.components
import qs.services

Column {
    property string title
    property string subtext
    spacing: 1
    Label { text: parent.title; width: parent.width; elide: Text.ElideRight; font.pixelSize: 14 }
    Label { visible: parent.subtext !== ""; text: parent.subtext; width: parent.width; elide: Text.ElideRight
            color: Theme.textDim; font.pixelSize: 12 }
}
