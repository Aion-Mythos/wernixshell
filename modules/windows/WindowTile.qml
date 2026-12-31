// One window as a tile: its icon and title over a live picture of it (its icon until there is one). Click to go to it,
// middle click or the cross to close it. The switcher and the previews of the taskbar and the dock are rows of these.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

Item {
    id: tile
    required property var toplevel               // a HyprlandToplevel
    property real pictureHeight: 120
    property bool live: false                    // keep the picture moving
    property bool shown: true                    // false while it is scrolled out of sight: no picture is taken
    property bool selected: false
    property bool roomy: false                   // larger text, and where the window is
    signal chosen()
    signal closeAsked()
    signal pointed(point where)                  // the pointer moved over it, in window coordinates

    readonly property int pad: 8
    readonly property int headHeight: roomy ? 52 : 36
    readonly property string appClass: toplevel?.lastIpcObject?.class || toplevel?.wayland?.appId || ""
    readonly property var entry: appClass === "" ? null : DesktopEntries.heuristicLookup(appClass)
    readonly property string appName: entry?.name ?? appClass
    readonly property string title: toplevel?.title || appName || "Window"
    readonly property string iconName: entry?.icon ?? appClass.toLowerCase()
    readonly property string workspace: toplevel?.workspace?.name ?? ""
    readonly property string place: workspace === "" ? "" : workspace.startsWith("special") ? "Special workspace" : "Workspace " + workspace
    readonly property bool hovered: mouse.containsMouse || cross.containsMouse
    readonly property color ink: selected ? Theme.textOnAccent : Theme.text

    implicitHeight: headHeight + pictureHeight + pad
    height: implicitHeight
    Accessible.role: Accessible.Button
    Accessible.name: title + (appName !== "" && appName !== title ? ", " + appName : "") + (roomy && place !== "" ? ", " + place : "")
    Accessible.selected: selected
    Accessible.onPressAction: chosen()

    CutShape {
        anchors.fill: parent
        topLeft: 12; bottomRight: 12
        fill: tile.selected ? Theme.accent : tile.hovered ? Theme.surfaceTop : Theme.surfaceHigh
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
        onPositionChanged: event => tile.pointed(mapToItem(null, event.x, event.y))
        onClicked: event => event.button === Qt.MiddleButton ? tile.closeAsked() : tile.chosen()
    }

    AppIcon {
        id: icon
        x: tile.pad + 4
        y: (tile.headHeight - height) / 2
        size: tile.roomy ? 28 : 20; width: size; height: size
        iconName: tile.iconName; label: tile.appName || tile.title
    }
    Column {
        anchors { left: icon.right; leftMargin: 8; right: parent.right; rightMargin: closeButton.visible ? 40 : 12 }
        y: (tile.headHeight - height) / 2
        Label {
            width: parent.width
            text: tile.title; textFormat: Text.PlainText; elide: Text.ElideRight; maximumLineCount: 1
            font.pixelSize: tile.roomy ? 15 : 13; font.weight: Font.DemiBold; color: tile.ink
        }
        Label {
            visible: tile.roomy && text !== ""
            width: parent.width
            text: tile.place; textFormat: Text.PlainText; elide: Text.ElideRight
            font.pixelSize: 12; color: tile.selected ? Theme.textOnAccent : Theme.textDim
        }
    }
    Rectangle {
        id: closeButton
        visible: tile.hovered || (tile.roomy && tile.selected)
        x: tile.width - width - tile.pad; y: (tile.headHeight - height) / 2
        width: 26; height: 26
        color: cross.containsMouse ? Theme.error : "transparent"
        Accessible.role: Accessible.Button
        Accessible.name: "Close " + tile.title
        Accessible.onPressAction: tile.closeAsked()
        Icon { anchors.centerIn: parent; text: "close"; size: 16; color: cross.containsMouse ? Theme.c("onError") : tile.ink }
        MouseArea { id: cross; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: tile.closeAsked() }
    }

    Rectangle {
        x: tile.pad; y: tile.headHeight
        width: tile.width - 2 * tile.pad; height: tile.pictureHeight
        color: Theme.background
        ScreencopyView {
            id: picture
            // The whole window, as large as fits.
            readonly property real k: sourceSize.width > 0 && sourceSize.height > 0 ? Math.min(parent.width / sourceSize.width, parent.height / sourceSize.height) : 0
            anchors.centerIn: parent
            width: Math.round(sourceSize.width * k); height: Math.round(sourceSize.height * k)
            captureSource: tile.shown ? tile.toplevel?.wayland ?? null : null
            live: tile.live
            visible: hasContent
        }
        AppIcon {
            visible: !picture.hasContent
            anchors.centerIn: parent
            size: Math.round(Math.min(64, tile.pictureHeight * 0.45)); width: size; height: size
            iconName: tile.iconName; label: tile.appName || tile.title
        }
    }
}
