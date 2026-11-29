// The side popup: one column on the right edge with a tall slider for volume above one for brightness, like the old
// shell's. It grows out of the edge.
// Volume has a Boost button: with it on, the slider goes up to 150% and the part above 100% is red.
// It slides out when you rest the cursor on the right edge (middle of the screen), and for a moment whenever the
// volume or brightness changes (keys, or another program), then slides back.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.components
import qs.services

Scope {
    id: osd
    property bool flash: false                   // shown for a moment because something changed
    property bool hovering: false                // cursor on the edge zone or on the panel
    property bool overZone: false
    property bool overPanel: false
    property bool enteredPanel: false            // the cursor has been on the panel since it opened
    function track() {
        if (overZone || overPanel) { leave.stop(); hovering = true; }
        else leave.restart();
    }
    // A still cursor may not report entering a panel that slides out under it, so the first close gets a longer delay.
    Timer { id: leave; interval: osd.enteredPanel ? 400 : 1800; onTriggered: { osd.hovering = false; osd.enteredPanel = false; } }
    property bool armed: false                   // ignore the values read at start-up
    readonly property bool shown: flash || hovering
    property bool boost: false                   // allow volume above 100%
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property real maxVolume: boost ? 1.5 : 1.0
    onVolumeChanged: if (volume > 1.001) boost = true        // already above 100% (set elsewhere): show the boosted range

    Timer { id: hide; interval: 1600; onTriggered: osd.flash = false }
    Timer { interval: 2500; running: true; onTriggered: osd.armed = true }
    function poke() { if (armed) { flash = true; hide.restart(); } }

    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Connections {
        target: osd.sink?.audio ?? null
        function onVolumeChanged() { osd.poke(); }
        function onMutedChanged() { osd.poke(); }
    }
    Connections { target: Brightness; function onChangedByUser() { osd.poke(); } }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            screen: modelData
            readonly property bool mine: (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            visible: mine && (osd.shown || panel.slide > 0.001)
            anchors { right: true }                       // pinned to the right edge, centred top to bottom
            margins.right: Theme.barRight                 // clear of a bar on the right
            implicitWidth: 110; implicitHeight: 440
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-osd"

            // One panel, drawn as a single shape with a curved join where it meets the right edge of the screen, so it
            // looks like it grows out of the frame (the same way as the dashboard).
            Item {
                id: panel
                readonly property real r: 12                  // curved joins at the edge
                readonly property real c: Theme.radius(18)    // the inner corners
                property real slide: osd.shown ? 1 : 0
                Behavior on slide { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutCubic } }
                width: 38 + r; height: 372 + r * 2
                anchors.verticalCenter: parent.verticalCenter
                x: parent.width - width * slide
                HoverHandler { onHoveredChanged: { osd.overPanel = hovered; if (hovered) osd.enteredPanel = true; osd.track(); } }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer
                    ShapePath {
                        id: sp
                        readonly property real w: panel.width
                        readonly property real h: panel.height
                        readonly property real r: panel.r
                        readonly property real c: panel.c
                        fillColor: Theme.panel
                        strokeColor: Theme.outline
                        strokeWidth: Theme.borderWidth
                        startX: sp.w; startY: 0
                        PathArc { x: sp.w - sp.r; y: sp.r; radiusX: sp.r; radiusY: sp.r; direction: PathArc.Clockwise }                      // join, top
                        PathLine { x: sp.c; y: sp.r }
                        PathArc { x: 0; y: sp.r + sp.c; radiusX: sp.c; radiusY: sp.c; direction: PathArc.Counterclockwise }                  // inner corner, top
                        PathLine { x: 0; y: sp.h - sp.r - sp.c }
                        PathArc { x: sp.c; y: sp.h - sp.r; radiusX: sp.c; radiusY: sp.c; direction: PathArc.Counterclockwise }               // inner corner, bottom
                        PathLine { x: sp.w - sp.r; y: sp.h - sp.r }
                        PathArc { x: sp.w; y: sp.h; radiusX: sp.r; radiusY: sp.r; direction: PathArc.Clockwise }                             // join, bottom
                    }
                }

                Column {
                    x: 6; y: panel.r + 14
                    width: 26
                    spacing: 7
                    Rectangle {      // the boost button: lets the volume go above 100%
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: 26; height: 26; radius: 13
                        color: osd.boost ? Theme.error : Theme.surfaceHigh
                        Icon { anchors.centerIn: parent; text: "bolt"; size: 16; color: osd.boost ? Theme.c("onError") : Theme.text }
                        TapHandler { onTapped: { osd.boost = !osd.boost; if (!osd.boost && osd.sink && osd.volume > 1) osd.sink.audio.volume = 1; } }
                    }
                    FilledSlider {
                        height: 140
                        icon: osd.sink?.audio?.muted ? "volume_off" : osd.volume > 0.5 ? "volume_up" : "volume_down"
                        value: osd.volume / osd.maxVolume
                        limit: osd.boost ? 1 / osd.maxVolume : 1
                        dim: osd.sink?.audio?.muted ?? false
                        onMoved: v => { if (osd.sink) osd.sink.audio.volume = v * osd.maxVolume; }
                        onIconClicked: { if (osd.sink) osd.sink.audio.muted = !osd.sink.audio.muted; }
                    }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(osd.volume * 100) + "%"; font.pixelSize: 11
                            color: osd.volume > 1.001 ? Theme.error : Theme.textDim }
                    FilledSlider {
                        visible: Brightness.available
                        height: 140
                        icon: "brightness_6"
                        value: Brightness.value
                        onMoved: v => Brightness.set(v)
                    }
                    Label { visible: Brightness.available; anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(Brightness.value * 100) + "%"; font.pixelSize: 11; color: Theme.textDim }
                }
            }
        }
    }

    // The thin strip on the right edge that opens the panel when the cursor rests on it.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { right: true }
            margins.right: Theme.barRight
            implicitWidth: 3; implicitHeight: 260
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-hotzone"
            HoverHandler { onHoveredChanged: { osd.overZone = hovered; osd.track(); } }
        }
    }
}
