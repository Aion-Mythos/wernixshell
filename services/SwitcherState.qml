// Whether the window switcher (Alt+Tab) is open, and whether any other panel is (the snap panel, or one of the rest).
pragma Singleton
import QtQuick
import Quickshell
import qs.services

Singleton {
    property bool open: false
    readonly property bool otherOpen: panelOpen || SnapState.open
    readonly property bool panelOpen: LauncherState.open || QuickState.open || ClipboardState.open || SessionState.open || KeybindsState.open || DashboardState.open
                                      || TodayState.open || OverviewState.open || Capture.open || Notifs.panelOpen || Notifs.drawerOpen || BeginnerState.notificationsOpen || PopoutState.current !== "" || Wallpapers.pickerOpen
    function closeOthers() {
        for (const other of [LauncherState, QuickState, ClipboardState, SessionState, KeybindsState, DashboardState, TodayState, OverviewState, SnapState, Capture]) other.open = false;
        Notifs.closePanels();
        BeginnerState.closeAll();
        PopoutState.close();
        Wallpapers.pickerOpen = false;
    }
}
