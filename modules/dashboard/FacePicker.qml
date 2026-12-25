// Choose your profile picture: a grid of the images in a folder (Pictures by default). Click one and it is copied to
// ~/.face, which the dashboard and the lock screen show. You can change the folder, or remove the picture.
import QtQuick
import QtQuick.Shapes
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Widgets
import qs.components
import qs.config
import qs.services

Rectangle {
    id: picker
    color: Theme.background                                   // fully solid: nothing shows through
    property string dir: Paths.home + "/Downloads"
    MouseArea { anchors.fill: parent }                      // clicks must not fall through to the tiles underneath

    property alias pathBox: path
    function go(folder) { dir = folder; path.text = folder; }
    Connections {
        target: DashboardState
        function onPickingChanged() { if (!DashboardState.picking) picker.cropSource = ""; }
        function onCropFileChanged() { if (DashboardState.cropFile !== "") picker.cropSource = DashboardState.cropFile; }
        function onCropSave() { picker.saveCrop(); }
    }
    property string cropSource: ""                          // the picture being cropped ("" = picking)
    function choose(path) { cropSource = path; }          // clicking a picture goes to the crop step
    // Save what is inside the hexagon as ~/.face: the stage is drawn to a 512 px picture and moved into place.
    function saveCrop() {
        stage.grabToImage(result => {
            const out = Paths.cache + "/face.png";
            Quickshell.execDetached(["mkdir", "-p", Paths.cache]);
            if (result.saveToFile(out)) {
                Quickshell.execDetached(["mv", "-f", out, Paths.home + "/.face"]);
                DashboardState.faceVersion++;
                DashboardState.picking = false; cropSource = "";
            }
        }, Qt.size(512, 512));
    }

    Row {
        id: head
        width: parent.width; spacing: 12
        Label { anchors.verticalCenter: parent.verticalCenter; text: picker.cropSource === "" ? "Choose your picture" : "Crop your picture"; font.pixelSize: 22; font.weight: Font.DemiBold; width: 220 }
        Pill { implicitHeight: 32; padding: 7; anchors.verticalCenter: parent.verticalCenter; color: Theme.surfaceHigh      // up one folder
            Icon { text: "arrow_upward"; size: 18 }
            onClicked: { picker.go(picker.dir.replace(/\/[^\/]+\/?$/, "") || "/") } }
        TextBox {
            id: path
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width - 220 - 12 * 4 - 32 - 90 - 32
            text: picker.dir
            onAccepted: t => { if (t.trim() !== "") picker.dir = t.trim().replace(/^~/, Paths.home); }
        }
        Pill { width: 90; implicitHeight: 32; anchors.verticalCenter: parent.verticalCenter; color: Theme.surfaceHigh
            Label { text: "Remove" }
            onClicked: { Quickshell.execDetached(["rm", "-f", Paths.home + "/.face"]); DashboardState.faceVersion++; DashboardState.picking = false; } }
        Pill { implicitHeight: 32; padding: 7; anchors.verticalCenter: parent.verticalCenter; color: Theme.surfaceHigh
            Icon { text: "close"; size: 18 }
            onClicked: DashboardState.picking = false }
    }

    Row {      // shortcuts to the usual folders
        id: places
        visible: picker.cropSource === ""
        y: head.y + head.height + 16; spacing: 8
        Repeater {
            model: [{ n: "Downloads", p: "/Downloads" }, { n: "Pictures", p: "/Pictures" }, { n: "Home", p: "" }]
            Rectangle {
                required property var modelData
                readonly property string target: Paths.home + modelData.p
                height: 30; width: chipText.implicitWidth + 24; radius: Theme.radius(8)
                readonly property bool on: picker.dir === target
                color: on ? Theme.accent : Theme.surfaceHigh
                Label { id: chipText; anchors.centerIn: parent; text: modelData.n; color: parent.on ? Theme.textOnAccent : Theme.text }
                TapHandler { onTapped: picker.go(parent.target) }
            }
        }
    }

    FolderListModel {
        id: files
        folder: Paths.url(picker.dir)
        nameFilters: ["*.png", "*.jpg", "*.jpeg", "*.webp", "*.PNG", "*.JPG", "*.JPEG"]
        showDirs: true
        showDotAndDotDot: false
        sortField: FolderListModel.Time
    }
    GridView {
        id: grid
        anchors { left: parent.left; right: parent.right; top: places.bottom; bottom: parent.bottom; topMargin: 16 }
        cellWidth: Math.floor(width / Math.floor(width / 130)); cellHeight: cellWidth
        clip: true
        visible: picker.cropSource === ""
        model: files
        delegate: Item {
            required property string filePath
            required property string fileName
            required property bool fileIsDir
            width: grid.cellWidth; height: width
            ClippingRectangle {
                anchors { fill: parent; rightMargin: 8; bottomMargin: 8 }
                radius: Theme.radius(8); color: fileIsDir ? Theme.c("secondaryContainer") : Theme.surfaceHigh
                border { width: hover.hovered ? 3 : 0; color: Theme.accent }
                Image { anchors.fill: parent; visible: !fileIsDir; source: fileIsDir ? "" : Paths.url(filePath); sourceSize: Qt.size(220, 220); fillMode: Image.PreserveAspectCrop; asynchronous: true }
                Column { anchors.centerIn: parent; visible: fileIsDir; spacing: 2
                    Icon { anchors.horizontalCenter: parent.horizontalCenter; text: "folder"; size: 34; color: Theme.c("onSecondaryContainer") }
                    Label { width: 90; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; text: fileName; font.pixelSize: 11; color: Theme.c("onSecondaryContainer") } }
                HoverHandler { id: hover }
                TapHandler { onTapped: { if (fileIsDir) picker.go(filePath); else picker.choose(filePath); } }
            }
        }
        Label { anchors.centerIn: parent; visible: files.count === 0; color: Theme.textDim; font.pixelSize: 15
                text: "No pictures in this folder. Type another folder above and press Enter." }
    }

    // The crop step: drag the picture, zoom with the slider or the mouse wheel; only the hexagon is kept.
    Item {
        id: cropView
        visible: picker.cropSource !== ""
        anchors { left: parent.left; right: parent.right; top: head.bottom; bottom: parent.bottom; topMargin: 24 }
        onVisibleChanged: if (visible) { zoom.value = 0; pic.x = (stage.width - pic.width) / 2; pic.y = (stage.height - pic.height) / 2; }

        Item {
            id: stage                                       // exactly what gets saved (the hexagon shows the final shape)
            width: 300; height: 300; clip: true
            Rectangle { anchors.fill: parent; color: Theme.surfaceHigh }
            Image {
                id: pic
                source: picker.cropSource === "" ? "" : Paths.url(picker.cropSource)
                sourceSize: Qt.size(1800, 1800)
                asynchronous: true
                fillMode: Image.Stretch
                onStatusChanged: if (status === Image.Ready) { zoom.value = 0; x = (stage.width - width) / 2; y = (stage.height - height) / 2; }      // centred when it has loaded
                // At zoom 0 the shorter side of the picture just fills the stage; zoom makes it bigger.
                readonly property real base: implicitWidth > 0 ? stage.width / Math.min(implicitWidth, implicitHeight) : 1
                readonly property real scaleNow: base * (1 + zoom.value * 3)
                width: implicitWidth * scaleNow; height: implicitHeight * scaleNow
                DragHandler {
                    xAxis { minimum: Math.min(0, stage.width - pic.width); maximum: Math.max(0, stage.width - pic.width) }
                    yAxis { minimum: Math.min(0, stage.height - pic.height); maximum: Math.max(0, stage.height - pic.height) }
                }
            }
            WheelHandler { onWheel: event => zoom.value = Math.max(0, Math.min(1, zoom.value + event.angleDelta.y / 1200)) }
        }
        Shape {                                              // dims everything outside the hexagon
            x: stage.x; width: stage.width; height: stage.height
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillRule: ShapePath.OddEvenFill
                fillColor: Qt.alpha(Theme.background, 0.72)
                strokeColor: Qt.alpha(Theme.text, 0.5); strokeWidth: 0
                startX: 0; startY: 0
                PathLine { x: 300; y: 0 } PathLine { x: 300; y: 300 } PathLine { x: 0; y: 300 } PathLine { x: 0; y: 0 }
                PathMove { x: 150; y: 0 }
                PathLine { x: 280; y: 75 } PathLine { x: 280; y: 225 } PathLine { x: 150; y: 300 }
                PathLine { x: 20; y: 225 } PathLine { x: 20; y: 75 } PathLine { x: 150; y: 0 }
            }
        }
        Column {
            x: 340; width: parent.width - 340; spacing: 18
            Label { width: parent.width; wrapMode: Text.Wrap; color: Theme.textDim; font.pixelSize: 15
                    text: "Drag the picture to move it. Zoom with the slider or the mouse wheel. Only the part inside the hexagon is kept." }
            Row { spacing: 12; width: parent.width
                Icon { anchors.verticalCenter: parent.verticalCenter; text: "zoom_out"; size: 22; color: Theme.textDim }
                Slider { id: zoom; width: parent.width - 100; anchors.verticalCenter: parent.verticalCenter; onMoved: v => value = v }
                Icon { anchors.verticalCenter: parent.verticalCenter; text: "zoom_in"; size: 22; color: Theme.textDim } }
            Row { spacing: 10
                Pill { padding: 18; implicitHeight: 44; color: Theme.accent; ink: Theme.textOnAccent
                    Label { text: "Use picture"; color: Theme.textOnAccent; font.pixelSize: 15 }
                    onClicked: picker.saveCrop() }
                Pill { padding: 18; implicitHeight: 44; color: Theme.surfaceHigh
                    Label { text: "Back"; font.pixelSize: 15 }
                    onClicked: picker.cropSource = "" } }
        }
    }
}
