// Wallpaper picker: a strip of big thumbnails along the bottom of the screen. Left and Right (or the wheel) move,
// Enter or a click picks, Esc or a click above the strip closes.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.config
import qs.modules.settings
import qs.services

Variants {
    model: Quickshell.screens
    PanelWindow {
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

        // The window calls reset() on the list each time it opens (an Item's `visible` doesn't follow the window).
        onVisibleChanged: if (visible) list.reset()

        MouseArea { anchors.fill: parent; onClicked: Wallpapers.pickerOpen = false }

        Item {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            height: 272

            CutShape { anchors.fill: parent; fill: Theme.panel; topRight: 56 }
            MouseArea { anchors.fill: parent }          // clicks on the strip itself must not close it

            Rectangle {                                 // the title block
                id: head
                width: 232; height: parent.height
                color: Theme.accent
                Label { x: 24; y: 24; width: parent.width - 32; text: "Wallpapers"; elide: Text.ElideRight
                        font.family: Theme.fontTitle; font.pixelSize: 28; color: Theme.textOnAccent }
                Label { x: 24; y: 68; text: list.count + (list.count === 1 ? " file" : " files"); color: Theme.textOnAccent }
                SettingsButton { x: 24; anchors { bottom: parent.bottom; bottomMargin: 24 } icon: "shuffle"; text: "Random"
                                 onClicked: Wallpapers.random() }
            }

            Label {
                visible: list.count === 0
                anchors { left: head.right; leftMargin: 32; verticalCenter: parent.verticalCenter }
                width: parent.width - head.width - 64; wrapMode: Text.WordWrap; color: Theme.textDim
                text: "No wallpapers yet. Put pictures in " + Settings.wallpaper.dir + "."
            }

            ListView {
                id: list
                anchors { left: head.right; leftMargin: 24; right: parent.right; rightMargin: 24; verticalCenter: parent.verticalCenter }
                height: 216
                orientation: ListView.Horizontal
                spacing: 12
                clip: true
                model: Wallpapers.files
                focus: true                               // receives the keyboard
                keyNavigationEnabled: true
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: Theme.dur(150)
                highlightRangeMode: ListView.ApplyRange
                preferredHighlightBegin: width / 2 - 160
                preferredHighlightEnd: width / 2 + 160
                onWidthChanged: positionViewAtIndex(currentIndex, ListView.Center)      // the window has no width yet at reset
                // Start on the current wallpaper each time the picker opens.
                function reset() {
                    currentIndex = Math.max(0, Wallpapers.files.indexOf(Wallpapers.current));
                    positionViewAtIndex(currentIndex, ListView.Center);
                    forceActiveFocus();
                }
                Keys.onReturnPressed: pick(currentIndex)
                Keys.onEnterPressed: pick(currentIndex)
                Keys.onEscapePressed: Wallpapers.pickerOpen = false
                Keys.onUpPressed: decrementCurrentIndex()
                Keys.onDownPressed: incrementCurrentIndex()
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Home) currentIndex = 0;
                    else if (event.key === Qt.Key_End) currentIndex = count - 1;
                    else return;
                    event.accepted = true;
                }
                WheelHandler { onWheel: event => event.angleDelta.y + event.angleDelta.x < 0 ? list.incrementCurrentIndex() : list.decrementCurrentIndex() }

                function pick(i) {
                    if (i < 0) return;
                    Wallpapers.set(Wallpapers.files[i]);
                    Wallpapers.pickerOpen = false;
                }

                delegate: Item {
                    id: thumb
                    required property string modelData
                    required property int index
                    width: 320; height: list.height
                    readonly property bool isCurrent: modelData === Wallpapers.current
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
                }
            }
        }
    }
}
