// The Start menu: a search box, your apps (or all of them), the results while you type, and at the bottom your name,
// Today, the Dashboard and Power. It follows LauncherState, so the launcher's keybind opens it.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.config
import qs.modules.beginner
import qs.modules.launcher
import qs.modules.notifications
import qs.services
import "../../utils/Layout.js" as Layout

Flyout {
    id: start
    name: "start"
    property bool typed: false                   // then Escape empties the box first
    escapes: !typed
    open: LauncherState.open
    cardWidth: 560; cardHeight: 640; atRight: false
    onCloseRequested: LauncherState.open = false
    onOpened: Hyprland.refreshToplevels()               // ask where the windows are

    FocusScope {
        id: menu
        property bool all: false
        property int current: 0
        readonly property string query: search.text.trim()
        readonly property var pinned: LauncherSearch.homeApps(12)
        readonly property var apps: all || pinned.length === 0 ? LauncherSearch.allApps("All") : pinned
        readonly property var results: query === "" ? [] : Layout.startResults(LauncherSearch.search(query))
        readonly property var items: query === "" ? apps : results
        onQueryChanged: current = 0
        onAllChanged: current = 0

        function activate(item) { if (item) LauncherSearch.activate(item, false); }
        function step(by) { current = Math.max(0, Math.min(items.length - 1, current + by)); }
        function leave(run) { LauncherState.open = false; run(); }
        Component.onCompleted: search.focusInput()

        SearchField {
            id: search
            width: parent.width
            placeholder: "Search"
            onTextChanged: start.typed = text !== ""
            Component.onDestruction: start.typed = false
            onKeyPressed: e => {
                const grid = menu.query === "";
                e.accepted = true;
                if (e.key === Qt.Key_Escape) search.text = "";
                else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) menu.activate(menu.items[menu.current]);
                else if (e.key === Qt.Key_Down) menu.step(grid ? pins.columns : 1);
                else if (e.key === Qt.Key_Up) menu.step(grid ? -pins.columns : -1);
                else if (e.key === Qt.Key_Right && grid) menu.step(1);
                else if (e.key === Qt.Key_Left && grid) menu.step(-1);
                else e.accepted = false;                 // everything else is typing
            }
        }

        Item {
            id: heading
            anchors { top: search.bottom; topMargin: 12; left: parent.left; right: parent.right }
            height: 32
            visible: menu.query === ""
            Label { anchors.verticalCenter: parent.verticalCenter; font.pixelSize: 15; font.weight: Font.Bold
                    text: menu.all || menu.pinned.length === 0 ? "All apps" : "Pinned" }
            TextButton {
                visible: menu.pinned.length > 0
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                text: menu.all ? "Back" : "All apps"
                onClicked: menu.all = !menu.all
            }
        }

        Item {
            anchors { top: heading.bottom; topMargin: 8; bottom: footer.top; bottomMargin: 12; left: parent.left; right: parent.right }
            StartPinned {
                id: pins
                anchors.fill: parent
                visible: menu.query === ""
                apps: menu.apps
                current: menu.current
                onActivated: item => menu.activate(item)
                onHovered: i => menu.current = i
            }
            StartResults {
                anchors.fill: parent
                visible: menu.query !== ""
                results: menu.results
                current: menu.current
                onActivated: item => menu.activate(item)
                onHovered: i => menu.current = i
            }
        }

        Item {
            id: footer
            anchors.bottom: parent.bottom
            width: parent.width; height: 48
            Rectangle { width: parent.width; height: 1; color: Theme.surfaceTop }
            Row {
                anchors { left: parent.left; bottom: parent.bottom }
                spacing: 8
                HexAvatar { size: 34; source: Paths.url(Paths.home + "/.face") }
                Label { anchors.verticalCenter: parent.verticalCenter; font.weight: Font.DemiBold; textFormat: Text.PlainText
                        text: Settings.lock.displayName !== "" ? Settings.lock.displayName : (Quickshell.env("USER") ?? "") }
            }
            Row {
                anchors { right: parent.right; bottom: parent.bottom }
                spacing: 2
                Repeater {
                    model: [{ icon: "today", text: "Today", run: () => TodayState.show(0) },
                            { icon: "dashboard", text: "Dashboard", run: () => DashboardState.open = true },
                            { icon: "power_settings_new", text: "Power", run: () => SessionState.open = true }]
                    TextButton {
                        required property var modelData
                        width: 40; implicitHeight: 36; quiet: true
                        icon: modelData.icon; tip: modelData.text
                        onClicked: menu.leave(modelData.run)
                    }
                }
            }
        }
    }
}
