// Previous, play/pause and next. The play button is a bigger solid pill in the accent colour; the other two are soft
// circles tinted with `ink`, so they sit well on any tile.
import QtQuick
import qs.components
import qs.services

Row {
    id: controls
    property var player
    property color ink: Theme.text
    spacing: 10
    readonly property bool playing: player?.isPlaying ?? false

    Repeater {
        model: [{ kind: "prev", icon: "skip_previous", ok: controls.player?.canGoPrevious },
                { kind: "play", icon: controls.playing ? "pause" : "play_arrow", ok: true },
                { kind: "next", icon: "skip_next", ok: controls.player?.canGoNext }]
        Rectangle {
            required property var modelData
            readonly property bool main: modelData.kind === "play"
            width: main ? 62 : 42; height: main ? 46 : 42
            radius: main ? 23 : 21
            opacity: modelData.ok ? 1 : 0.4
            color: main ? Theme.accent : Qt.alpha(controls.ink, hover.hovered ? 0.22 : 0.14)
            Behavior on color { ColorAnimation { duration: Theme.dur(120) } }
            Icon { anchors.centerIn: parent; text: modelData.icon; size: main ? 30 : 24; color: main ? Theme.textOnAccent : controls.ink }
            HoverHandler { id: hover }
            TapHandler {
                onTapped: {
                    if (!modelData.ok || !controls.player) return;
                    if (modelData.kind === "prev") controls.player.previous();
                    else if (modelData.kind === "next") controls.player.next();
                    else controls.player.togglePlaying();
                }
            }
        }
    }
}
