// A card above the taskbar, on the focused monitor: the Start menu, quick settings and notifications stand in one.
// Escape, or a click beside it, asks to close it.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs.components
import qs.services

Scope {
    id: flyout
    required property string name                // said to Drawer on opening, so the other panels close
    property bool open: false
    property bool escapes: true                  // false while the content uses Escape itself
    property int cardWidth: 420
    property int cardHeight: 600
    property bool atRight: true                  // at the right edge, else in the middle
    default property Component content           // fills the card; made anew each time it opens
    signal closeRequested()
    signal opened()

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: (flyout.open || card.shown > 0.001) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            margins.bottom: Theme.barBottom
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-flyout"
            WlrLayershell.keyboardFocus: flyout.open ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None

            MouseArea { anchors.fill: parent; enabled: flyout.open; onClicked: flyout.closeRequested() }
            Shortcut { sequence: "Escape"; enabled: flyout.open && flyout.escapes && !(Notifs.replyCard && !Notifs.replyCard.popup); onActivated: flyout.closeRequested() }

            Item {
                id: card
                property real shown: flyout.open ? 1 : 0
                Behavior on shown { NumberAnimation { duration: Theme.dur(220); easing.type: Theme.ease } }
                width: Math.min(flyout.cardWidth, win.width - 16)
                height: Math.min(flyout.cardHeight, win.height - 16)
                x: flyout.atRight ? win.width - width - 8 : (win.width - width) / 2
                y: win.height - (height + 8) * shown
                opacity: shown

                CutShape { anchors.fill: parent; fill: Theme.panel; topLeft: 28; topRight: 28 }
                MouseArea { anchors.fill: parent }          // clicks on the card itself must not close it
                Loader {
                    anchors { fill: parent; margins: 24 }
                    focus: true
                    active: flyout.open || card.shown > 0.001
                    sourceComponent: flyout.content
                }
            }
        }
    }
    onOpenChanged: {
        if (!open) { Drawer.closing(name); return; }
        PopoutState.close();
        Drawer.opening(name);
        opened();
    }
    Connections { target: Drawer; function onOpening(name) { if (name !== flyout.name && flyout.open) flyout.closeRequested(); } }
    // A popout asked for from the taskbar. One that shows by itself (a drive was plugged in) leaves the flyout alone.
    Connections { target: PopoutState; function onCurrentChanged() { if (PopoutState.current !== "" && !PopoutState.hoverOpened && flyout.open) flyout.closeRequested(); } }
}
