// Whether the dashboard is open.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool open: false
    // Its page in Settings has a live picture of it. Settings keeps its page loaded after closing, so the page alone is not enough.
    readonly property bool previewed: SettingsState.open && SettingsState.query === "" && SettingsState.subPages.length === 0 && !(Theme.beginner && SettingsState.atHome)
                                      && SettingsIndex.pages[SettingsState.page]?.file === "DashboardPage"
    readonly property bool showing: open || previewed
    function toggle() { open = !open; }
}
