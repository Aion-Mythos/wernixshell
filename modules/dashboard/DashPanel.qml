// The dashboard itself. The bar's clock grows into it: the panel starts as the capsule around that clock and stretches
// away from the bar's edge, while the clock slides and swells into the big clock strip. Closing plays it backwards.
import QtQuick
import qs.modules.bar
import qs.services

Item {
    id: root
    property string screenName
    // Building the tabs and showing the window takes a moment. Until the first frame is on the screen the bar keeps its
    // clock and nothing moves, so the start of the growth is not lost.
    property bool ready: false
    property real shown: DashboardState.open && ready ? 1 : 0          // 0 = the bar's clock, 1 = the full panel
    Behavior on shown { NumberAnimation { duration: Theme.dur(380); easing.type: Easing.OutCubic } }

    readonly property real unit: Theme.barHeight / 36          // the bar is laid out for 36 px and scaled (Bar.qml)
    readonly property bool atTop: !Theme.barVertical && !Theme.barAtBottom
    readonly property int strip: 68                            // height of the clock strip, on the bar's side
    readonly property int contentY: (atTop ? strip : 0) + 84
    property rect from: Qt.rect(0, 0, 0, 0)                    // the capsule around the bar's clock, in screen coordinates
    readonly property rect to: {
        const w = 812, h = 648, near = (middle, size, space) => Math.max(8, Math.min(space - size - 8, middle - size / 2));
        return Theme.barVertical
            ? Qt.rect(Theme.barPosition === "left" ? from.x : from.x + from.width - w, near(from.y + from.height / 2, h, height), w, h)
            : Qt.rect(near(from.x + from.width / 2, w, width), atTop ? from.y : from.y + from.height - h, w, h);
    }
    function mix(a, b) { return a + (b - a) * shown; }

    // Where the clock is now: it moves with the bar style, the tray and the time, so it is measured at each opening.
    function measure() {
        const u = unit, clock = DashboardState.clocks[screenName];
        const barX = Theme.barPosition === "right" ? width - Theme.barHeight : 0, barY = Theme.barAtBottom ? height - Theme.barHeight : 0;
        // No clock to be found: grow out of the middle of the bar.
        let cx = Theme.barVertical ? barX + Theme.barHeight / 2 : width / 2, cy = Theme.barVertical ? height / 2 : barY + Theme.barHeight / 2;
        let w = 180 * u, h = 40 * u;
        if (clock) {
            const p = clock.mapToItem(null, clock.width / 2, clock.height / 2);
            cx = barX + p.x; cy = barY + p.y; w = clock.width * u; h = clock.height * u;
        }
        if (Theme.barVertical) { w = 32 * u; h += 12 * u; } else { w += 24 * u; h = 32 * u; }
        from = Qt.rect(cx - w / 2, cy - h / 2, w, h);
    }
    Connections { target: DashboardState; function onOpenChanged() { root.measure(); } }
    Connections {
        target: root.Window.window
        enabled: !root.ready
        function onFrameSwapped() { if (DashboardState.open) root.ready = true; }
    }
    Component.onCompleted: measure()

    Rectangle {
        id: panel
        x: root.mix(root.from.x, root.to.x); y: root.mix(root.from.y, root.to.y)
        width: root.mix(root.from.width, root.to.width); height: root.mix(root.from.height, root.to.height)
        radius: root.mix(Theme.radius(16) * root.unit, Theme.radius(26))
        color: Theme.panel
        border { width: Theme.borderWidth; color: Theme.outline }
        clip: true
        MouseArea { anchors.fill: parent }          // clicks inside must not close it
        HoverHandler { onHoveredChanged: DashboardState.panelHover(hovered) }

        // Laid out at full size and kept still on the screen, so the panel uncovers it instead of squeezing it.
        Item {
            x: root.to.x - panel.x; y: root.to.y - panel.y
            width: root.to.width; height: root.to.height
            opacity: Math.max(0, (root.shown - 0.35) / 0.65)
            Loader {
                id: content
                active: DashboardState.open || root.shown > 0.001          // build the tabs only while the dashboard is showing
                x: 16; y: root.contentY
                source: ["DashTab.qml", "MediaTab.qml", "PerformanceTab.qml", "WeatherTab.qml"][DashboardState.tab]
                // A tab fades and rises into place when you switch to it.
                onLoaded: slideIn.restart()
                ParallelAnimation {
                    id: slideIn
                    NumberAnimation { target: content; property: "opacity"; from: 0; to: 1; duration: Theme.dur(220); easing.type: Easing.OutCubic }
                    NumberAnimation { target: content; property: "y"; from: root.contentY + 14; to: root.contentY; duration: Theme.dur(260); easing.type: Easing.OutCubic }
                }
            }
            FacePicker {
                visible: DashboardState.picking
                x: 16; y: root.contentY; width: 780; height: 480
            }
            TabBar { x: 16; y: root.contentY - 70; width: 780 }
            Rectangle { x: 16; y: root.atTop ? root.strip : parent.height - root.strip; width: 780; height: 1; color: Theme.outline }
        }

        // Drawn at its big size and scaled down to the bar's at the start, so it stays sharp once open.
        Clock {
            id: clock
            size: 36
            readonly property real cx: root.mix(root.from.x + root.from.width / 2, root.to.x + root.to.width / 2) - panel.x
            readonly property real cy: root.mix(root.from.y + root.from.height / 2, root.to.y + (root.atTop ? root.strip / 2 : root.to.height - root.strip / 2)) - panel.y
            x: cx - width / 2; y: cy - height / 2
            scale: root.mix(14 * root.unit / size, 1)
            opacity: Theme.barVertical ? root.shown : 1          // a vertical bar stacks its clock, so there it fades in
            TapHandler { onTapped: DashboardState.open = false }
            HoverHandler { cursorShape: Qt.PointingHandCursor }
        }
    }
}
