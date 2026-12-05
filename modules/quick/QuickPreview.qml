// The pane on the right of Quick (when the panel is wide): a closer look at the selected result. Pictures show a
// thumbnail, text files their first lines, folders and apps their details, the calculator its answer in big type.
import QtQuick
import Quickshell.Io
import qs.components
import qs.services
import "../../utils/QuickMatch.js" as Match

Item {
    id: pane
    clip: true
    property var item: null
    readonly property bool isFile: item !== null && item.source === "files"
    readonly property bool isPicture: item !== null && ((isFile && item.kind === "file" && item.thumb !== "") || (item.source === "clipboard" && item.thumb !== ""))
    readonly property string textPath: isFile && item.kind === "file" && Match.isText(item.path) && (item.size ?? 0) < 400000 ? item.path : ""
    property string snippet: ""
    readonly property string clipText: item !== null && item.source === "clipboard" && item.thumb === "" ? item.full : ""

    // Label and value pairs under the title.
    readonly property var facts: {
        const i = item;
        if (!i || i.hint) return [];
        if (i.source === "files") {
            const out = [["Kind", i.kind === "dir" ? "Folder" : (Match.extension(i.path) !== "" ? Match.extension(i.path).toUpperCase() + " file" : "File")]];
            if (i.kind !== "dir" && i.size !== undefined) out.push(["Size", Match.size(i.size)]);
            if (i.mtime) out.push(["Modified", Match.ago(i.mtime, Date.now())]);
            out.push(["Where", Match.tidy(Match.dirname(i.path), QuickSearch.home)]);
            return out;
        }
        if (i.source === "apps") return [["Command", (i.entry.execString ?? "").split(/\s+/)[0].split("/").pop()], ["Category", (i.entry.categories ?? [])[0] ?? "Application"]];
        if (i.source === "windows") return [["App", i.className], ["Workspace", i.workspace]];
        if (i.source === "settings") return [["Page", i.entry ? SettingsIndex.pageOf(i.entry.page).name : i.page.name]];
        if (i.source === "calc") return [["Expression", i.expression]];
        if (i.source === "commands") return i.command ? [["Shell", "sh -c"], ["Where", "In a terminal"]] : [];
        if (i.source === "web") return [["Address", i.url]];
        if (i.source === "clipboard") return [["Length", i.full.length + " characters"]];
        return [];
    }

    FileView {
        id: reader
        path: pane.textPath
        printErrors: false
        onLoaded: pane.snippet = text().slice(0, 2400)
        onPathChanged: pane.snippet = ""
    }

    Column {
        visible: pane.item !== null
        x: 22; y: 22; width: parent.width - 44
        spacing: 14

        Item {            // the big visual
            width: parent.width; height: 150
            // A picture
            Image {
                visible: pane.isPicture && status === Image.Ready
                anchors.fill: parent
                source: pane.isPicture ? "file://" + pane.item.thumb : ""
                sourceSize.width: 640; sourceSize.height: 400
                fillMode: Image.PreserveAspectFit; asynchronous: true; cache: false
            }
            // The first lines of a text file or a copied text
            Rectangle {
                visible: pane.snippet !== "" || pane.clipText !== ""
                anchors.fill: parent; radius: Theme.radius(10)
                color: Qt.alpha(Theme.text, 0.05); border { width: 1; color: Theme.outline }
                Text {
                    anchors { fill: parent; margins: 10 }
                    text: pane.clipText !== "" ? pane.clipText.slice(0, 900) : pane.snippet
                    color: Theme.text; font.family: Theme.fontMono; font.pixelSize: 11
                    wrapMode: Text.WrapAnywhere; elide: Text.ElideRight; clip: true
                    maximumLineCount: 10
                }
            }
            // The answer of the calculator
            Label {
                visible: pane.item !== null && pane.item.source === "calc"
                anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: pane.item?.big ?? ""; font.pixelSize: 40; font.weight: Font.DemiBold; elide: Text.ElideRight
                fontSizeMode: Text.HorizontalFit; minimumPixelSize: 18
            }
            // The emoji itself
            Text {
                visible: pane.item !== null && (pane.item.emoji ?? "") !== ""
                anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter
                text: pane.item?.emoji ?? ""; font.pixelSize: 96
            }
            // Everything else: its icon, large
            QuickIcon {
                visible: !pane.isPicture && pane.snippet === "" && pane.clipText === "" && pane.item !== null && pane.item.source !== "calc" && (pane.item.emoji ?? "") === ""
                anchors.centerIn: parent
                item: pane.item ?? ({}); size: 84
            }
        }

        Label { width: parent.width; text: pane.item?.title ?? ""; font.pixelSize: 16; font.weight: Font.DemiBold; wrapMode: Text.Wrap; maximumLineCount: 2; elide: Text.ElideRight
                visible: pane.item !== null && pane.item.source !== "calc" }
        Label { width: parent.width; text: pane.item?.sub ?? ""; color: Theme.textDim; font.pixelSize: 12; wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                visible: text !== "" && pane.item !== null && ["apps", "windows", "settings", "web"].includes(pane.item.source) }

        Rectangle { width: parent.width; height: 1; color: Theme.outline; visible: pane.facts.length > 0 }
        Column {
            width: parent.width; spacing: 8
            Repeater {
                model: pane.facts
                Row {
                    id: fact
                    required property var modelData
                    width: parent.width; spacing: 10
                    Label { width: 76; text: fact.modelData[0]; color: Theme.textDim; font.pixelSize: 12 }
                    Label { width: parent.width - 86; text: fact.modelData[1]; font.pixelSize: 12; elide: Text.ElideMiddle }
                }
            }
        }
    }
}
