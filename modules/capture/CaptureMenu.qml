// The capture menu: take a screenshot, record the screen, pick a colour or copy text, in the drawer. This file is the drawer; what is
// in it is CapturePanel.qml, and the work is done by services/Capture.qml. Open it with:
//   qs -c wernixshell ipc call capture toggle      or      hl.bind("SUPER + CTRL + S", hl.dsp.global("wernixshell:capture"))
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.services

Scope {
    GlobalShortcut { appid: "wernixshell"; name: "capture"; description: "Open the capture menu"; onPressed: Capture.toggle() }
    GlobalShortcut { appid: "wernixshell"; name: "captureText"; description: "Copy the text in an area of the screen"; onPressed: Capture.copyText() }

    // One at a time. The drawers and Quick see to each other (services/Drawer.qml); these are the rest.
    readonly property bool otherOpen: SessionState.open || OverviewState.open || PopoutState.current !== ""
    onOtherOpenChanged: if (otherOpen) Capture.open = false
    Connections {
        target: Capture
        function onOpenChanged() {
            if (!Capture.open) return;
            SessionState.open = false; OverviewState.open = false;
            PopoutState.close();
        }
    }

    // Capture.qml waits for this to be false before it takes the picture.
    Binding { target: Capture; property: "menuShowing"; value: windows.instances.some(w => w.showing) }

    Variants {
        id: windows
        model: Quickshell.screens
        DrawerWindow {
            name: "capture"; title: "Capture"; open: Capture.open
            onCloseRequested: Capture.open = false
            onOpenChanged: if (open) panel.focusFirst()
            onShowingChanged: if (showing && open) panel.focusFirst()
            CapturePanel { id: panel; anchors.fill: parent }
        }
    }
}
