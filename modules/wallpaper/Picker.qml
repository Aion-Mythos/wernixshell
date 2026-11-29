// Wallpaper picker: a centered grid of thumbnails. Arrows move, Enter picks, Esc closes.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.services

Variants {
    model: Quickshell.screens
    PanelWindow {
        required property var modelData
        screen: modelData
        visible: Wallpapers.pickerOpen && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
        anchors { top: true; bottom: true; left: true; right: true }
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // The window calls reset() on the grid each time it opens (an Item's `visible` doesn't follow the window).
        onVisibleChanged: if (visible) grid.reset()

        MouseArea { anchors.fill: parent; onClicked: Wallpapers.pickerOpen = false }

        Rectangle {
            anchors.centerIn: parent
            width: 4 * grid.cellWidth + 32
            // header + as many 128px rows as there are wallpapers (max 3 rows visible), capped to the screen
            height: Math.min(parent.height * 0.85, 52 + Math.min(3, Math.ceil(Wallpapers.files.length / 4)) * grid.cellHeight + 16)
            radius: Theme.radius(18)
            color: Theme.background
            border { width: Theme.borderWidth; color: Theme.outline }

            Row {
                id: header
                x: 16; height: 52; width: parent.width - 32
                Label { text: "Wallpapers"; font.pixelSize: 16; font.weight: Font.DemiBold
                        width: parent.width - 90; anchors.verticalCenter: parent.verticalCenter }
                Pill {
                    anchors.verticalCenter: parent.verticalCenter
                    Icon { text: "shuffle"; size: 16 }
                    Label { text: "Random" }
                    onClicked: Wallpapers.random()
                }
            }

            GridView {
                id: grid
                x: 16; y: header.height
                width: parent.width - 32
                height: parent.height - header.height - 16
                cellWidth: 212; cellHeight: 128
                clip: true
                model: Wallpapers.files
                focus: true                               // receives the keyboard (arrow keys move the highlight)
                keyNavigationEnabled: true
                highlightMoveDuration: 0
                // Start on the current wallpaper each time the picker opens.
                function reset() { currentIndex = Math.max(0, Wallpapers.files.indexOf(Wallpapers.current)); forceActiveFocus(); }
                Keys.onReturnPressed: pick(currentIndex)
                Keys.onEscapePressed: Wallpapers.pickerOpen = false

                function pick(i) {
                    if (i < 0) return;
                    Wallpapers.set(Wallpapers.files[i]);
                    Wallpapers.pickerOpen = false;
                }

                delegate: Item {
                    required property string modelData
                    required property int index
                    width: grid.cellWidth; height: grid.cellHeight
                    readonly property bool isCurrent: modelData === Wallpapers.current
                    readonly property bool isVideo: Wallpapers.isVideo(modelData)

                    Rectangle {
                        anchors { fill: parent; margins: 4 }
                        radius: Theme.radius(10)
                        color: Theme.surface
                        clip: true
                        // Selection ring: accent when current, lighter when keyboard-highlighted.
                        border { width: isCurrent || GridView.isCurrentItem ? 2 : 0
                                 color: isCurrent ? Theme.accent : Theme.textDim }

                        Image {
                            anchors { fill: parent; margins: 2 }
                            visible: !isVideo
                            source: isVideo ? "" : "file://" + modelData
                            sourceSize: Qt.size(320, 180)    // small decode = cheap thumbnails
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                        Column {                              // videos have no thumbnail: icon + name
                            anchors.centerIn: parent; visible: isVideo; spacing: 4
                            Icon { anchors.horizontalCenter: parent.horizontalCenter; text: "movie"; size: 32 }
                            Label { text: modelData.split("/").pop(); font.pixelSize: 11; color: Theme.textDim }
                        }
                        MouseArea {
                            anchors.fill: parent
                            onClicked: grid.pick(index)
                        }
                    }
                }
            }
        }
    }
}
