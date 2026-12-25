// The drawer: a sheet, as high as the screen, that slides out of the rail with a panel in it. The far corners are cut.
// It opens on the focused monitor; Escape, or a click beside it, asks to close it. Only one is open at a time.
//   Variants { model: Quickshell.screens; DrawerWindow { name: "clipboard"; open: ...; onCloseRequested: ...; <content> } }
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.services

PanelWindow {
    id: win
    required property var modelData
    required property string name
    property bool open: false
    property int drawerWidth: 480
    property bool full: false                 // the whole screen beside the rail, without cut corners
    property string title: ""                 // large, at the top; without one the content starts there
    property int keyboard: WlrKeyboardFocus.Exclusive
    property bool escapes: true               // false while the content uses Escape itself
    default property alias content: body.data
    property alias corner: cornerRow.data        // small things at the right of the title
    readonly property bool showing: visible   // the content can load on this
    signal closeRequested()
    onOpenChanged: if (open) Drawer.opening(name); else if (visible) Drawer.closing(name)
    Connections { target: Drawer; function onOpening(name) { if (name !== win.name && win.open) win.closeRequested(); } }

    property bool fromTop: false              // a full one that comes down from the top
    property bool fromRight: false            // slide out of the right side of the screen, wherever the rail is
    readonly property bool right: fromRight || Theme.barPosition === "right"
    screen: modelData
    visible: (open || sheet.shown > 0.001) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
    anchors { top: true; bottom: true; left: true; right: true }
    margins { top: Theme.barTop; bottom: Theme.barBottom; left: Theme.barLeft; right: Theme.barRight }      // the rail stays in reach
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "wernixshell-drawer"
    WlrLayershell.keyboardFocus: open ? keyboard : WlrKeyboardFocus.None

    Rectangle { anchors.fill: parent; color: Theme.c("scrim"); opacity: win.full ? 0 : 0.3 * sheet.shown }
    MouseArea { anchors.fill: parent; enabled: win.open; onClicked: win.closeRequested() }
    Shortcut { sequence: "Escape"; enabled: win.open && win.escapes; onActivated: win.closeRequested() }

    Item {
        id: sheet
        property real shown: win.open ? 1 : 0
        Behavior on shown { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutQuint } }
        width: win.full ? win.width : Math.min(win.drawerWidth, win.width - 40); height: win.height
        y: win.fromTop ? -height * (1 - shown) : 0
        x: win.fromTop ? 0 : win.right ? win.width - width * shown : -width * (1 - shown)
        readonly property int cut: win.full ? 0 : 56
        CutShape {
            anchors.fill: parent; fill: Theme.panel
            topRight: win.right ? 0 : sheet.cut; bottomRight: topRight
            topLeft: win.right ? sheet.cut : 0; bottomLeft: topLeft
        }
        MouseArea { anchors.fill: parent }          // clicks on the sheet itself must not close it

        Label { id: heading; visible: text !== ""; x: 32; y: 30; text: win.title; font.family: Theme.fontTitle; font.pixelSize: 28 }
        Row { id: cornerRow; anchors { right: parent.right; rightMargin: 64; verticalCenter: heading.verticalCenter } spacing: 12 }
        FocusScope {
            id: body
            focus: true
            anchors { fill: parent; leftMargin: 32; rightMargin: 32; topMargin: win.title === "" ? 32 : 92; bottomMargin: 32 }
        }
    }
}
