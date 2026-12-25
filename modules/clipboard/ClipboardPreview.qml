// The selected clipboard entry, large: the full text in the mono font (wrapped, scrolled), a picture as large as fits, or
// a colour as a swatch. Above it, what kind it is and how big it is; below it, Copy (the main action) and Delete.
import QtQuick
import Quickshell.Io
import qs.components
import qs.services
import "../../utils/Clipboard.js" as Clip

Item {
    id: preview
    property var entry: null                 // { id, text, isImage, thumb } or null
    property string emptyText: ""
    property string emptyHint: ""
    readonly property string kind: entry ? Clip.kind(entry.text, entry.isImage) : ""
    readonly property var kindNames: ({ text: "Text", link: "Link", colour: "Colour", picture: "Picture" })
    // The list holds only the first 100 characters of an entry, so the whole text is read when it is selected.
    property string full: ""                 // at most 100,000 characters
    readonly property string shownText: full || (entry?.text ?? "")
    onEntryChanged: { full = ""; if (entry && !entry.isImage) read.restart(); }
    Timer { id: read; interval: 60; onTriggered: { decode.running = false; decode.exec(["cliphist", "decode", preview.entry.id]); } }
    Process { id: decode; stdout: StdioCollector { onStreamFinished: if (decode.command[2] === preview.entry?.id) preview.full = text.slice(0, 100000) } }

    signal copyRequested()
    signal removeRequested()

    // Nothing selected: say why, and what to do next.
    Column {
        anchors.centerIn: parent
        visible: !preview.entry
        spacing: 6
        Label { visible: preview.emptyText !== ""; anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, preview.width); elide: Text.ElideRight; text: preview.emptyText; font.pixelSize: 15; color: Theme.text }
        Label { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, preview.width); wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter; text: preview.emptyHint; font.pixelSize: 13; color: Theme.textDim }
    }

    Row {
        id: meta
        visible: !!preview.entry
        spacing: 12
        Label { text: preview.kindNames[preview.kind] ?? ""; font.family: Theme.fontTitle; font.pixelSize: 18 }
        Label { anchors.verticalCenter: parent.verticalCenter; text: preview.entry ? Clip.facts(preview.entry.isImage ? preview.entry.text : preview.shownText, preview.entry.isImage) : ""; font.pixelSize: 13; color: Theme.textDim }
    }

    Item {
        id: body
        visible: !!preview.entry
        anchors { left: parent.left; right: parent.right; top: meta.bottom; topMargin: 14; bottom: actions.top; bottomMargin: 18 }

        Flickable {
            visible: preview.kind === "text" || preview.kind === "link"
            anchors.fill: parent
            clip: true; boundsBehavior: Flickable.StopAtBounds
            contentWidth: width; contentHeight: fullText.height
            Label {
                id: fullText
                width: parent.width
                text: preview.shownText; textFormat: Text.PlainText
                font.family: Theme.fontMono; font.pixelSize: 13
                wrapMode: Text.Wrap
            }
        }
        Image {
            visible: preview.kind === "picture"
            anchors.fill: parent
            source: preview.kind === "picture" ? Paths.url(preview.entry.thumb) + "?" + ClipboardHistory.thumbsReady : ""
            fillMode: Image.PreserveAspectFit; asynchronous: true; cache: false
        }
        Column {
            visible: preview.kind === "colour"
            spacing: 14
            Rectangle {
                width: body.width; height: 170; radius: Theme.radius(20)
                color: preview.kind === "colour" ? preview.entry.text.trim() : "transparent"
                border { width: 1; color: Theme.outline }
            }
            Label { text: preview.entry ? preview.entry.text.trim() : ""; font.family: Theme.fontMono; font.pixelSize: 22 }
        }
    }

    Row {
        id: actions
        visible: !!preview.entry
        anchors { left: parent.left; bottom: parent.bottom }
        spacing: 8
        CutShape {
            width: 130; height: 44; topRight: 14; fill: Theme.accent
            Label { anchors.centerIn: parent; text: "Copy"; color: Theme.textOnAccent; font.pixelSize: 15 }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: preview.copyRequested() }
        }
        CutShape {
            width: 110; height: 44; fill: removeHover.hovered ? Theme.surfaceTop : Theme.surfaceHigh
            Label { anchors.centerIn: parent; text: "Delete"; color: Theme.error; font.pixelSize: 15 }
            HoverHandler { id: removeHover; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: preview.removeRequested() }
        }
        Label { height: 44; leftPadding: 4; text: "Enter copies\nDelete removes"; color: Theme.textDim }
    }
}
