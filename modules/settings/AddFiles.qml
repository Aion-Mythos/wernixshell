// The add box at the top of the wallpaper pages: one Add button opens a file chooser, the picked files are listed for
// a yes/no, and on yes they are copied into the wallpaper folder (the grid below picks them up by itself).
// Files can also be dragged onto the box. The line at the bottom says where they are stored.
import QtQuick
import QtQuick.Dialogs
import Quickshell
import qs.components
import qs.config
import qs.services

Rectangle {
    id: box
    property string kind: "image"   // "image" or "video"
    property var pending: []         // picked files waiting for the yes/no
    readonly property string noun: kind === "video" ? "videos" : "images"

    width: parent?.width ?? 400
    height: col.implicitHeight + 32
    radius: Theme.radius(12)
    color: drop.containsDrag ? Qt.alpha(Theme.accent, 0.12) : SettingsState.cardFill
    border { width: drop.containsDrag ? 2 : 1; color: drop.containsDrag ? Theme.accent : Theme.outline }
    Behavior on color { ColorAnimation { duration: Theme.dur(120) } }

    function ask(paths) {
        const re = kind === "video" ? /\.(mp4|webm|mkv)$/i : /\.(jpe?g|png|webp)$/i;
        pending = paths.filter(p => re.test(p));
        if (!pending.length) Toasts.show("block", "Nothing to add", "Pick " + (kind === "video" ? ".mp4, .webm or .mkv" : ".jpg, .png or .webp") + " files.");
    }
    function confirm() {
        Wallpapers.add(pending);
        Toasts.show("check_circle", "Added " + pending.length + " " + (pending.length === 1 ? noun.slice(0, -1) : noun), "Copied to " + Settings.wallpaper.dir);
        pending = [];
    }
    function name(p) { return p.slice(p.lastIndexOf("/") + 1); }

    FileDialog {
        id: dialog
        title: "Add " + box.noun
        fileMode: FileDialog.OpenFiles
        currentFolder: "file://" + Paths.home + (box.kind === "video" ? "/Videos" : "/Pictures")
        nameFilters: box.kind === "video" ? ["Videos (*.mp4 *.webm *.mkv)"] : ["Images (*.jpg *.jpeg *.png *.webp)"]
        onAccepted: box.ask(selectedFiles.map(u => decodeURIComponent(String(u).replace(/^file:\/\//, ""))))
    }

    Column {
        id: col
        anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
        spacing: 12

        // Idle: the Add button and the drag hint.
        Row {
            visible: box.pending.length === 0
            spacing: 14
            IconChip { icon: "add"; text: "Add " + box.noun; accent: true; onClicked: dialog.open() }
            Label { anchors.verticalCenter: parent.verticalCenter; text: "or drop them here"; color: Theme.textDim }
        }

        // Asking: what will be copied, then yes or no.
        Label {
            visible: box.pending.length > 0
            width: parent.width; wrapMode: Text.Wrap
            text: "Add " + box.pending.length + " " + (box.pending.length === 1 ? box.noun.slice(0, -1) : box.noun) + " to your wallpapers?"
            font.pixelSize: 15
        }
        Label {
            visible: box.pending.length > 0
            width: parent.width; wrapMode: Text.Wrap; maximumLineCount: 4; elide: Text.ElideRight
            text: box.pending.map(box.name).join(" · ")
            color: Theme.textDim
        }
        Row {
            visible: box.pending.length > 0
            spacing: 10
            IconChip { icon: "check"; text: "Add"; accent: true; onClicked: box.confirm() }
            IconChip { icon: "close"; text: "Cancel"; onClicked: box.pending = [] }
        }

        // Where the files live, with a way to look or move it.
        Row {
            spacing: 6
            Icon { anchors.verticalCenter: parent.verticalCenter; text: "folder"; size: 18; color: Theme.textDim }
            Label { anchors.verticalCenter: parent.verticalCenter; text: "Stored in " + Settings.wallpaper.dir; color: Theme.textDim; font.pixelSize: 13 }
            Label {
                anchors.verticalCenter: parent.verticalCenter; leftPadding: 10; text: "Open"; color: Theme.text; font.underline: true; font.pixelSize: 13
                TapHandler { onTapped: Quickshell.execDetached(["xdg-open", Wallpapers.dir]) }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
            Label {
                anchors.verticalCenter: parent.verticalCenter; leftPadding: 10; text: "Change"; color: Theme.text; font.underline: true; font.pixelSize: 13
                TapHandler { onTapped: SettingsState.pushPage("pages/FolderBrowser.qml") }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }

    DropArea {
        id: drop
        anchors.fill: parent
        onDropped: d => box.ask(d.urls.map(u => decodeURIComponent(String(u).replace(/^file:\/\//, ""))))
    }
}
