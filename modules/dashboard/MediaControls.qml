// Previous, play/pause and next. The play button is a hexagon in the accent colour; the other two are small tiles tinted with
// `ink`, so they sit well on any block. Tab reaches them, Enter or Space presses the one you are on.
import QtQuick
import qs.components
import qs.services

Row {
    id: controls
    property var player
    property color ink: Theme.text
    spacing: 10
    readonly property bool playing: player?.isPlaying ?? false

    function focusPlay() { buttons.itemAt(1).forceActiveFocus(); }
    Repeater {
        id: buttons
        model: [{ kind: "prev", icon: "skip_previous" }, { kind: "play", icon: "play_arrow" }, { kind: "next", icon: "skip_next" }]
        Item {
            id: button
            required property var modelData
            readonly property bool main: modelData.kind === "play"
            readonly property bool ok: main || ((modelData.kind === "prev" ? controls.player?.canGoPrevious : controls.player?.canGoNext) ?? false)
            readonly property bool lit: hover.hovered || activeFocus
            function press() {
                if (!ok || !controls.player) return;
                if (modelData.kind === "prev") controls.player.previous();
                else if (modelData.kind === "next") controls.player.next();
                else controls.player.togglePlaying();
            }
            width: main ? 56 : 42; height: 64
            opacity: ok ? 1 : 0.4
            activeFocusOnTab: ok
            Keys.onReturnPressed: press()
            Keys.onEnterPressed: press()
            Keys.onSpacePressed: press()
            Hex { visible: button.main; anchors.centerIn: parent; size: 64; fill: Theme.accent; line: button.activeFocus ? controls.ink : "transparent"; lineWidth: 2 }
            Rectangle { visible: !button.main; anchors.centerIn: parent; width: 42; height: 42; radius: Theme.radius(8)
                        color: Qt.alpha(controls.ink, button.lit ? 0.24 : 0.12) }
            Icon { anchors.centerIn: parent; text: button.main && controls.playing ? "pause" : button.modelData.icon; size: button.main ? 32 : 24; color: button.main ? Theme.textOnAccent : controls.ink }
            HoverHandler { id: hover; cursorShape: button.ok ? Qt.PointingHandCursor : Qt.ArrowCursor }
            TapHandler { onTapped: button.press() }
        }
    }
}
