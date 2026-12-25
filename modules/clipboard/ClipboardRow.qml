// One row of the clipboard list: an icon for the kind of entry (a picture gets a small thumbnail) and the start of it.
// The selected row is a solid accent block.
import QtQuick
import qs.components
import qs.services
import "../../utils/Clipboard.js" as Clip

CutShape {
    id: row
    required property var modelData
    property bool selected: false
    readonly property string kind: Clip.kind(modelData.text, modelData.isImage)
    signal chosen()
    readonly property color ink: selected ? Theme.textOnAccent : Theme.text
    height: 52; topRight: 14
    fill: selected ? Theme.accent : hover.hovered ? Theme.surfaceHigh : "transparent"
    HoverHandler { id: hover }
    TapHandler { onTapped: row.chosen() }

    Icon {
        visible: row.kind !== "picture"
        x: 12; anchors.verticalCenter: parent.verticalCenter
        text: row.kind === "link" ? "link" : row.kind === "colour" ? "palette" : "notes"
        size: 20; color: row.selected ? row.ink : Theme.textDim
    }
    Image {
        visible: row.kind === "picture"
        x: 8; anchors.verticalCenter: parent.verticalCenter
        width: 40; height: 30; clip: true
        source: row.kind === "picture" ? Paths.url(row.modelData.thumb) + "?" + ClipboardHistory.thumbsReady : ""
        fillMode: Image.PreserveAspectFit; asynchronous: true; cache: false
    }
    Label {
        anchors { left: parent.left; right: parent.right; leftMargin: row.kind === "picture" ? 60 : 44; rightMargin: 12; verticalCenter: parent.verticalCenter }
        text: row.kind === "picture" ? row.modelData.text : Clip.oneLine(row.modelData.text); textFormat: Text.PlainText
        elide: Text.ElideRight; wrapMode: Text.NoWrap; color: row.ink
    }
}
