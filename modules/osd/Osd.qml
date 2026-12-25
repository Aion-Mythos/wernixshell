// The volume and brightness bar: one slim, tall panel at the middle of the screen edge across from the rail. It slides out
// when you rest the cursor on that edge, and for a moment whenever the volume or brightness changes (keys, or another program).
// Volume has a boost button: with it on, the slider goes up to 150% and the part above 100% is red.
// While the control panel or the biggest dashboard is open it stays away: the same sliders are there.
import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import Quickshell.Wayland
import qs.components
import qs.modules.popouts
import qs.services

Scope {
    id: root
    property bool flash: false                   // shown for a moment because something changed
    readonly property bool rightEdge: Theme.barPosition !== "right"
    property bool hovering: false                // the cursor is on the edge or on the panel
    property bool overZone: false
    property bool overPanel: false
    property bool enteredPanel: false            // the cursor has been on the panel since it opened
    function track() {
        if (overZone || overPanel) { leave.stop(); hovering = true; }
        else leave.restart();
    }
    // A still cursor may not report entering a panel that slides out under it, so the first close gets a longer delay.
    Timer { id: leave; interval: root.enteredPanel ? 400 : 1800; onTriggered: { root.hovering = false; root.enteredPanel = false; } }

    property bool boost: false                   // allow volume above 100%
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: sink?.audio?.volume ?? 0
    readonly property real maxVolume: boost ? 1.5 : 1.0
    onVolumeChanged: if (volume > 1.001) boost = true        // already above 100% (set elsewhere): show the boosted range
    function toggleBoost() { boost = !boost; if (!boost && sink && volume > 1) sink.audio.volume = 1; }

    property bool armed: false                   // ignore the values read at start-up
    Timer { interval: 2500; running: true; onTriggered: root.armed = true }
    Timer { id: hide; interval: 1600; onTriggered: root.flash = false }
    function poke() { if (armed && !Notifs.listed) { flash = true; hide.restart(); } }

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }
    Connections {
        target: root.sink?.audio ?? null
        function onVolumeChanged() { root.poke(); }
        function onMutedChanged() { root.poke(); }
    }
    Connections { target: Brightness; function onChangedByUser() { root.poke(); } }
    Connections { target: Notifs; function onListedChanged() { if (Notifs.listed) root.flash = false; } }

    Variants {
        model: Quickshell.screens
        PanelWindow {
            id: win
            required property var modelData
            readonly property bool open: root.flash || root.hovering
            screen: modelData
            visible: (open || sheet.shown > 0.001) && (Hyprland.focusedMonitor?.name ?? modelData.name) === modelData.name
            anchors { left: !root.rightEdge; right: root.rightEdge }          // centred top to bottom
            implicitWidth: 72; implicitHeight: list.implicitHeight + 40
            mask: Region { item: sheet }
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-osd"

            CutShape {
                id: sheet
                property real shown: win.open ? 1 : 0
                Behavior on shown { NumberAnimation { duration: Theme.dur(260); easing.type: Easing.OutQuint } }
                width: win.width; height: win.height
                x: (root.rightEdge ? 1 : -1) * width * (1 - shown)
                fill: Theme.panel
                topLeft: root.rightEdge ? 20 : 0; bottomLeft: topLeft; topRight: root.rightEdge ? 0 : 20; bottomRight: topRight
                HoverHandler { onHoveredChanged: { root.overPanel = hovered; if (hovered) root.enteredPanel = true; root.track(); } }

                Column {
                    id: list
                    anchors.centerIn: parent
                    spacing: 8
                    HexButton {      // boost: lets the volume go above 100%
                        id: boost
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: 40; tip: "Allow more than 100%"
                        base: root.boost ? Theme.error : Theme.surfaceHigh; ink: root.boost ? Theme.c("onError") : Theme.text
                        onClicked: root.toggleBoost()
                        Icon { anchors.horizontalCenter: parent.horizontalCenter; text: "bolt"; size: 20; color: boost.ink }
                    }
                    TallSlider {
                        text: "Volume"; iconButton: true
                        icon: off ? "volume_off" : root.volume > 0.5 ? "volume_up" : "volume_down"
                        off: root.sink?.audio?.muted ?? false
                        value: root.volume / root.maxVolume; limit: 1 / root.maxVolume
                        onMoved: v => { if (root.sink) root.sink.audio.volume = v * root.maxVolume; }
                        onIconClicked: { if (root.sink) root.sink.audio.muted = !root.sink.audio.muted; }
                    }
                    Label { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(root.volume * 100) + "%"; font.weight: Font.DemiBold; color: root.volume > 1.001 ? Theme.error : Theme.text }
                    Item { visible: Brightness.available; width: 1; height: 4 }
                    TallSlider {
                        visible: Brightness.available
                        text: "Brightness"; icon: "brightness_6"
                        value: Brightness.value
                        onMoved: v => Brightness.set(v)
                    }
                    Label { visible: Brightness.available; anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(Brightness.value * 100) + "%"; font.weight: Font.DemiBold }
                }
            }
        }
    }

    // The thin strip on the edge across from the rail that opens the one with both.
    Variants {
        model: Quickshell.screens
        PanelWindow {
            required property var modelData
            screen: modelData
            anchors { left: Theme.barPosition === "right"; right: Theme.barPosition !== "right" }
            implicitWidth: 3; implicitHeight: 260
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: "wernixshell-hotzone"
            HoverHandler { onHoveredChanged: { root.overZone = hovered; root.track(); } }
        }
    }
}
