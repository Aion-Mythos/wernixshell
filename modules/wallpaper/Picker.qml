// Wallpaper picker: a strip of big thumbnails along the bottom of the screen. Left and Right (or the wheel) move,
// Enter or a click picks, typing searches by file name, Ctrl+F or the star makes a favourite. Esc empties the search, then
// closes; a click above the strip closes too.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.settings
import qs.services
import "../../utils/Fuzzy.js" as Fuzzy
import "../../utils/Wallpapers.js" as Logic

Scope {
    id: picker
    function close() { Wallpapers.pickerOpen = false; }
    function addPictures() {      // in Settings, on top of its page
        close();
        SettingsState.show("WallpaperStyle");
        SettingsState.pushPage("pages/Wallpapers.qml");
        SettingsState.open = true;
    }

    // One panel at a time, in both layouts: opening it closes the others, and it closes when one of them opens.
    Connections {
        target: Wallpapers
        function onPickerOpenChanged() {
            if (!Wallpapers.pickerOpen) { Drawer.closing("picker"); return; }
            PopoutState.close();
            Drawer.opening("picker");
        }
    }
    Connections { target: Drawer; function onOpening(name) { if (name !== "picker") picker.close(); } }
    // Not for a popout that shows by itself (a drive was plugged in).
    Connections { target: PopoutState; function onCurrentChanged() { if (PopoutState.current !== "" && !PopoutState.hoverOpened) picker.close(); } }
    Connections { target: SettingsState; function onOpenChanged() { if (SettingsState.open) picker.close(); } }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: Wallpapers.pickerOpen && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            margins { top: Theme.barTop; bottom: Theme.barBottom; left: Theme.barLeft; right: Theme.barRight }      // the rail stays in reach
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-picker"
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

            // What the strip shows: everything, only the favourites, or what matches the search, the best match first.
            property bool starred: false
            readonly property string now: Wallpapers.on(modelData.name)             // the wallpaper of this screen
            readonly property var shown: Logic.matching(starred ? Wallpapers.files.filter(f => Wallpapers.isFavourite(f)) : Wallpapers.files, search.text, Fuzzy.score)
            readonly property bool typed: search.text.trim() !== ""
            onStarredChanged: if (visible) Qt.callLater(list.settle)

            // The window calls reset() on the list each time it opens (an Item's `visible` doesn't follow the window).
            onVisibleChanged: if (visible) list.reset()
            // The wheel on the bar button, or Random: the strip goes along.
            onNowChanged: if (visible) list.follow()

            MouseArea { anchors.fill: parent; onClicked: picker.close() }
            Shortcut { sequence: "Escape"; onActivated: { if (search.text !== "") search.text = ""; else picker.close(); } }

            Item {
                id: strip
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 272

                // The keys of the strip, from the search field or a button of the title block.
                Keys.onPressed: event => key(event)
                function key(event) {
                    if (event.key === Qt.Key_Left || event.key === Qt.Key_Up) list.decrementCurrentIndex();
                    else if (event.key === Qt.Key_Right || event.key === Qt.Key_Down) list.incrementCurrentIndex();
                    else if (event.key === Qt.Key_Home) list.currentIndex = 0;
                    else if (event.key === Qt.Key_End) list.currentIndex = list.count - 1;
                    else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) list.pick(list.currentIndex);
                    else if (event.key === Qt.Key_F && event.modifiers === Qt.ControlModifier) Wallpapers.toggleFavourite(win.shown[list.currentIndex] ?? "");
                    else return;
                    event.accepted = true;
                }

                CutShape { anchors.fill: parent; fill: Theme.panel; topRight: 56 }
                MouseArea { anchors.fill: parent }          // clicks on the strip itself must not close it

                Rectangle {                                 // the title block
                    id: head
                    width: 232; height: parent.height
                    color: Theme.accent
                    Label { x: 24; y: 24; width: parent.width - 32; text: "Wallpapers"; elide: Text.ElideRight
                            font.family: Theme.fontTitle; font.pixelSize: 28; color: Theme.textOnAccent }
                    Label { x: 24; y: 64; width: parent.width - 48; elide: Text.ElideRight; color: Theme.textOnAccent
                            text: list.count + (list.count === 1 ? " file" : " files") + (ScreenWallpapers.on ? ", " + win.modelData.name : "") }
                    PickerSearch {
                        id: search
                        x: 24; y: 104; width: parent.width - 48
                        visible: Wallpapers.files.length > 0
                        onKeyed: event => strip.key(event)
                        onTextChanged: if (win.visible) Qt.callLater(list.settle)
                    }
                    Row {
                        x: 24; anchors { bottom: parent.bottom; bottomMargin: 24 }
                        spacing: 8
                        SettingsButton { icon: "shuffle"; text: "Random"
                                         visible: Wallpapers.images.length > 1
                                         onClicked: Wallpapers.random(win.modelData.name) }
                        PickerStar { on: win.starred; visible: Wallpapers.files.length > 0; onClicked: { win.starred = !win.starred; search.focusInput(); } }
                    }
                }

                Column {                                    // an empty folder: what everyone starts with
                    visible: Wallpapers.files.length === 0
                    anchors { left: head.right; leftMargin: 32; right: parent.right; rightMargin: 64; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Label { width: parent.width; wrapMode: Text.WordWrap; text: "No wallpapers yet"; font.pixelSize: 18; font.weight: Font.DemiBold }
                    Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim
                            text: "Pictures and videos in " + Settings.wallpaper.dir + " show here." }
                    Item { width: 1; height: 8 }
                    SettingsButton { id: adder; kind: "primary"; icon: "add"; text: "Add pictures"; onClicked: picker.addPictures() }
                }

                Column {                                    // nothing found
                    visible: list.count === 0 && Wallpapers.files.length > 0
                    anchors { left: head.right; leftMargin: 32; right: parent.right; rightMargin: 64; verticalCenter: parent.verticalCenter }
                    spacing: 6
                    Label { width: parent.width; elide: Text.ElideRight; font.pixelSize: 18; font.weight: Font.DemiBold; textFormat: Text.PlainText
                            text: win.typed ? "Nothing matches \u201c" + search.text.trim() + "\u201d" : "No favourites yet" }
                    Label { width: parent.width; wrapMode: Text.WordWrap; color: Theme.textDim
                            text: !win.typed ? "Point at a picture and press its star, or press Ctrl+F on the selected one."
                                : win.starred ? "Only your favourites are searched now." : "Esc empties the search." }
                }

                ListView {
                    id: list
                    anchors { left: head.right; leftMargin: 24; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                    height: 216
                    orientation: ListView.Horizontal
                    spacing: 12
                    clip: true
                    model: ScriptModel { values: win.shown }          // keeps the pictures that stay while you type
                    visible: count > 0
                    readonly property int total: Wallpapers.files.length          // the folder changed while the picker is open
                    onTotalChanged: if (win.visible) Qt.callLater(settle)
                    keyNavigationEnabled: false               // the search field has the keyboard, see strip.key
                    boundsBehavior: Flickable.StopAtBounds
                    highlightMoveDuration: Theme.dur(150)
                    highlightRangeMode: ListView.ApplyRange
                    preferredHighlightBegin: width / 2 - 160
                    preferredHighlightEnd: width / 2 + 160
                    onWidthChanged: positionViewAtIndex(currentIndex, ListView.Center)      // the window has no width yet at reset
                    // Start on the current wallpaper each time the picker opens.
                    function reset() {
                        search.text = "";
                        win.starred = false;
                        settle();
                        if (Wallpapers.files.length > 0) search.focusInput(); else adder.forceActiveFocus();
                    }
                    // What is shown changed: go to the best match, without a search to the wallpaper in use.
                    function settle() {
                        currentIndex = win.typed ? 0 : Math.max(0, win.shown.indexOf(win.now));
                        positionViewAtIndex(currentIndex, ListView.Center);
                    }
                    function follow() { const i = win.shown.indexOf(win.now); if (i >= 0) currentIndex = i; }
                    WheelHandler { onWheel: event => event.angleDelta.y + event.angleDelta.x < 0 ? list.incrementCurrentIndex() : list.decrementCurrentIndex() }

                    function pick(i) {
                        if (i < 0 || i >= count) return;
                        Wallpapers.setOn(win.shown[i], win.modelData.name);
                        picker.close();
                    }

                    delegate: Item {
                        id: thumb
                        required property string modelData
                        required property int index
                        width: 320; height: list.height
                        Accessible.role: Accessible.Button
                        Accessible.name: modelData.split("/").pop() + (isCurrent ? ", in use" : "")
                        Accessible.onPressAction: list.pick(index)
                        readonly property bool isCurrent: modelData === win.now
                        readonly property bool isVideo: Wallpapers.isVideo(modelData)

                        Rectangle { anchors.fill: parent; color: Theme.surfaceHigh }
                        Image {
                            anchors.fill: parent
                            source: thumb.isVideo ? "" : Paths.url(thumb.modelData)
                            sourceSize: Qt.size(640, 432)    // small decode = cheap thumbnails
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        Column {                              // videos have no thumbnail: icon + name
                            anchors.centerIn: parent; visible: thumb.isVideo; spacing: 4
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; text: "movie"; size: 32 }
                            Label { width: 280; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideMiddle
                                    text: thumb.modelData.split("/").pop(); font.pixelSize: 11; color: Theme.textDim }
                        }
                        Rectangle {                           // the keyboard's one
                            anchors.fill: parent; color: "transparent"
                            border { width: thumb.ListView.isCurrentItem ? 4 : 0; color: Theme.text }
                        }
                        CutCorners { size: 28 }
                        Rectangle {
                            visible: thumb.isCurrent
                            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; leftMargin: 28 }
                            height: 26; color: Theme.accent
                            Label { x: 10; height: parent.height; text: "In use"; color: Theme.textOnAccent; font.pixelSize: 12 }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: list.pick(thumb.index)
                        }
                        HoverHandler { id: hover }
                        WallpaperStar { x: 10; y: 10; path: thumb.modelData; near: hover.hovered || thumb.ListView.isCurrentItem }
                    }
                }
            }
        }
    }
}
