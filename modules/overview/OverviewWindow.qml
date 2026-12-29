// One window in the workspace overview: a live picture of it, or its icon until there is one. Click to go to it, drag it
// to another workspace, middle click or the cross to close it.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services

Item {
    id: win
    required property var modelData              // { key, toplevel, place }
    property bool live: false
    signal chosen()
    signal closeAsked()
    signal floatToggled()
    signal movedTo(var workspace)                // dropped on this workspace
    readonly property var toplevel: modelData.toplevel
    readonly property string appClass: toplevel.lastIpcObject?.class ?? toplevel.wayland?.appId ?? ""
    readonly property bool floating: !!toplevel.lastIpcObject?.floating
    readonly property bool dragging: mouse.drag.active
    readonly property bool hovered: mouse.containsMouse || cross.containsMouse || floatMouse.containsMouse
    x: modelData.place.x; y: modelData.place.y; width: modelData.place.w; height: modelData.place.h

    Item {
        id: body                                 // moves while you drag it, and goes back into its place after
        width: win.width; height: win.height
        opacity: win.dragging ? 0.8 : 1
        Drag.active: mouse.drag.active
        Drag.source: win
        Drag.hotSpot: Qt.point(mouse.mouseX - x, mouse.mouseY - y)

        Rectangle { anchors.fill: parent; color: Theme.surfaceHigh }
        ScreencopyView {
            id: picture
            anchors.fill: parent
            captureSource: win.toplevel.wayland
            live: win.live
            visible: hasContent
        }
        AppIcon {
            readonly property int fit: Math.max(16, Math.min(picture.hasContent ? 28 : 56, Math.min(win.width, win.height) * 0.4))
            size: fit; width: fit; height: fit
            anchors { horizontalCenter: parent.horizontalCenter; bottom: picture.hasContent ? parent.bottom : undefined; bottomMargin: 6; verticalCenter: picture.hasContent ? undefined : parent.verticalCenter }
            iconName: DesktopEntries.heuristicLookup(win.appClass)?.icon ?? win.appClass.toLowerCase(); label: win.appClass || win.toplevel.title
        }
        Rectangle {      // the outline: stronger under the pointer
            anchors.fill: parent; color: "transparent"
            border { width: win.hovered || win.dragging ? 3 : 1; color: win.hovered || win.dragging ? Theme.accent : Theme.outline }
        }
    }
    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
        drag { target: body; threshold: 8 }
        property bool moved: false               // a drag ends in a click too, which must not count as one
        onPressed: moved = false
        onPositionChanged: if (drag.active) moved = true
        onReleased: {
            const target = body.Drag.target;
            if (moved && target) win.movedTo(target.workspace);
            body.x = 0; body.y = 0;
        }
        onCanceled: { body.x = 0; body.y = 0; }
        onClicked: event => {
            if (moved) return;
            if (event.button === Qt.MiddleButton) win.closeAsked();
            else if (event.button === Qt.RightButton) win.floatToggled();
            else win.chosen();
        }
    }
    Rectangle {
        visible: win.hovered && !win.dragging && win.width > 90 && win.height > 40
        anchors { right: closeBtn.left; rightMargin: 4; top: parent.top; topMargin: 6 }
        width: 26; height: 26
        color: floatMouse.containsMouse || win.floating ? Theme.accent : Theme.surfaceTop
        Icon { anchors.centerIn: parent; text: win.floating ? "grid_view" : "select_window"; size: 16; color: floatMouse.containsMouse || win.floating ? Theme.textOnAccent : Theme.text }
        MouseArea { id: floatMouse; anchors.fill: parent; hoverEnabled: true; onClicked: win.floatToggled() }
    }
    Rectangle {
        id: closeBtn
        visible: win.hovered && !win.dragging && win.width > 60 && win.height > 40
        anchors { right: parent.right; top: parent.top; margins: 6 }
        width: 26; height: 26
        color: cross.containsMouse ? Theme.error : Theme.surfaceTop
        Icon { anchors.centerIn: parent; text: "close"; size: 16; color: cross.containsMouse ? Theme.c("onError") : Theme.text }
        MouseArea { id: cross; anchors.fill: parent; hoverEnabled: true; onClicked: win.closeAsked() }
    }
}
