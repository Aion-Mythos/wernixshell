// The dashboard: a panel that hangs from the top centre with the time, weather, music, system use and a calendar.
// Open it with the bar button, a Hyprland keybind (hl.dsp.global("wernixshell:dashboard")) or:
//   qs -c wernixshell ipc call dashboard toggle
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.modules.popouts
import qs.services

Scope {
    GlobalShortcut {
        appid: "wernixshell"; name: "dashboard"; description: "Toggle the dashboard"
        onPressed: DashboardState.toggle()
    }
    IpcHandler {
        target: "dashboard"
        function toggle(): void { DashboardState.toggle(); }
        function openTab(tab: int): void { DashboardState.show(tab); }           // open on a tab: 0 Dash, 1 Media, 2 Performance, 3 Weather
        function pickFace(): void { DashboardState.show(0); DashboardState.picking = true; }      // opens the picture chooser (for testing)
        function cropTest(file: string): void { DashboardState.show(0); DashboardState.picking = true; DashboardState.cropFile = file; }
        function cropSave(): void { DashboardState.cropSave(); }
    }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            visible: (DashboardState.open || panel.shown > 0.001) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { top: true; bottom: true; left: true; right: true }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-popouts"          // shares the popouts' blur rule
            WlrLayershell.keyboardFocus: DashboardState.open ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

            MouseArea { anchors.fill: parent; enabled: DashboardState.open; onClicked: DashboardState.open = false }
            Shortcut { sequence: "Escape"; enabled: DashboardState.open; onActivated: DashboardState.open = false }
            Connections { target: DashboardState; function onOpenChanged() { } }

            // The panel hangs from the top edge of the screen and grows out of it, like the old shell: it is drawn as one
            // shape with a concave "fillet" at each top corner, so it looks joined to the edge instead of laid over it.
            Item {
                id: panel
                readonly property real r: 24                    // radius of the curved joins at the top edge
                readonly property real corner: Theme.radius(26) // the bottom corners
                property real shown: DashboardState.open ? 1 : 0
                Behavior on shown { NumberAnimation { duration: Theme.dur(300); easing.type: Easing.OutCubic } }
                anchors.horizontalCenter: parent.horizontalCenter
                width: 812 + r * 2; height: 592
                y: -height * (1 - shown)
                MouseArea { x: panel.r; width: 812; height: parent.height }          // clicks inside must not close it
                HoverHandler { onHoveredChanged: DashboardState.panelHover(hovered) }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        id: sp
                        readonly property real w: panel.width
                        readonly property real h: panel.height
                        readonly property real r: panel.r
                        readonly property real c: panel.corner
                        fillColor: Theme.panel
                        strokeColor: Theme.outline
                        strokeWidth: Theme.borderWidth
                        startX: 0; startY: 0
                        PathArc { x: sp.r; y: sp.r; radiusX: sp.r; radiusY: sp.r; direction: PathArc.Clockwise }                // join, left
                        PathLine { x: sp.r; y: sp.h - sp.c }
                        PathArc { x: sp.r + sp.c; y: sp.h; radiusX: sp.c; radiusY: sp.c; direction: PathArc.Counterclockwise }     // bottom left
                        PathLine { x: sp.w - sp.r - sp.c; y: sp.h }
                        PathArc { x: sp.w - sp.r; y: sp.h - sp.c; radiusX: sp.c; radiusY: sp.c; direction: PathArc.Counterclockwise } // bottom right
                        PathLine { x: sp.w - sp.r; y: sp.r }
                        PathArc { x: sp.w; y: 0; radiusX: sp.r; radiusY: sp.r; direction: PathArc.Clockwise }                // join, right
                    }
                }

                Loader {
                    id: content
                    active: DashboardState.open || panel.shown > 0.001          // build the tabs only while the dashboard is showing
                    x: panel.r + 16; y: tabs.y + tabs.height + 14
                    source: ["DashTab.qml", "MediaTab.qml", "PerformanceTab.qml", "WeatherTab.qml"][DashboardState.tab]
                    // A tab fades and rises into place when you switch to it.
                    onLoaded: slideIn.restart()
                    ParallelAnimation {
                        id: slideIn
                        NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: Theme.dur(220); easing.type: Easing.OutCubic }
                        NumberAnimation { target: content; property: "y"; from: tabs.y + tabs.height + 14 + 14; to: tabs.y + tabs.height + 14; duration: Theme.dur(260); easing.type: Easing.OutCubic }
                    }
                }
                FacePicker {
                    visible: DashboardState.picking
                    x: panel.r + 16; y: content.y; width: 780; height: 480
                }
                TabBar { id: tabs; x: panel.r + 16; y: 14; width: 812 - 32 }
            }
        }
    }

    // The hot zone: a thin invisible strip at the top middle of each screen. Resting the cursor there opens the dashboard.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { top: true }
            implicitWidth: 360; implicitHeight: 3
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-hotzone"
            HoverHandler { onHoveredChanged: DashboardState.zoneHover(hovered) }
        }
    }
}
