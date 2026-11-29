// A small music player on the desktop (behind your windows): cover, title and artist, a progress line you can click or
// drag to seek, shuffle / previous / play / next / repeat, a volume slider and a switch between players. It shows only while a player exists. Where it sits is a setting.
import QtQuick
import Quickshell.Widgets
import Quickshell.Services.Mpris
import qs.components
import qs.config
import qs.modules.dashboard
import qs.services

Item {
    id: widget
    anchors.fill: parent
    Song { id: song }                                   // finds the player and follows its position
    readonly property var player: song.player
    readonly property string pos: Settings.desktop.playerPosition
    visible: Settings.desktop.player && player !== null
    opacity: Settings.ready ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 600 } }

    function mmss(s) { s = Math.max(0, Math.round(s)); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0"); }
    readonly property real length: player?.length ?? 0

    Glass {
        id: card
        width: 340; height: 212
        radius: Theme.radius(26)
        glassLevel: 0.6
        readonly property int margin: 72
        property real dragX: 0
        property real dragY: 0
        readonly property real presetX: widget.pos.endsWith("Left") ? margin + Theme.barLeft : widget.pos.endsWith("Right") ? widget.width - width - margin - Theme.barRight : (widget.width - width) / 2
        readonly property real presetY: widget.pos.startsWith("top") ? margin : widget.pos.startsWith("bottom") ? widget.height - height - margin - Theme.barBottom : (widget.height - height) / 2
        x: (Settings.desktop.playerX >= 0 ? Settings.desktop.playerX * Math.max(0, widget.width - width) : presetX) + dragX
        y: (Settings.desktop.playerY >= 0 ? Settings.desktop.playerY * Math.max(0, widget.height - height) : presetY) + dragY
        DragHandler {           // drag the card anywhere; the buttons still get their taps
            target: null
            onTranslationChanged: { card.dragX = translation.x; card.dragY = translation.y; }
            onActiveChanged: if (!active) {
                const fx = Math.max(0, Math.min(1, card.x / Math.max(1, widget.width - card.width)));
                const fy = Math.max(0, Math.min(1, card.y / Math.max(1, widget.height - card.height)));
                card.dragX = 0; card.dragY = 0;
                Settings.setMany("desktop", { playerX: fx, playerY: fy });
            }
        }

        Row {                                             // cover + words
            x: 16; y: 16; spacing: 14
            ClippingRectangle {
                width: 64; height: 64; radius: Theme.radius(16); color: Theme.surfaceHigh
                Image { anchors.fill: parent; source: widget.player?.trackArtUrl ?? ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(128, 128) }
                Icon { anchors.centerIn: parent; visible: !(widget.player?.trackArtUrl); text: "music_note"; size: 28; color: Theme.textDim }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter; width: card.width - 32 - 64 - 14; spacing: 2
                Label { width: parent.width; elide: Text.ElideRight; text: widget.player?.trackTitle || "Unknown track"; font.family: Theme.fontHeading; font.pixelSize: 17; font.weight: Font.DemiBold }
                Label { width: parent.width; elide: Text.ElideRight; text: widget.player?.trackArtist || widget.player?.identity || ""; color: Theme.textDim; font.pixelSize: 13 }
                Label { visible: song.playerCount > 1; width: parent.width; elide: Text.ElideRight; text: (widget.player?.identity ?? "") + "  ⇄"; color: Theme.accent; font.pixelSize: 11
                        TapHandler { onTapped: song.cycle() } }                 // several players open: tap to switch
            }
        }

        Item {                                            // progress line with the times either side
            x: 16; y: 96; width: parent.width - 32; height: 16
            Label { id: played; text: widget.mmss(track.dragging ? track.dragValue * widget.length : song.position); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.textDim; anchors.verticalCenter: parent.verticalCenter }
            Label { id: left; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: "-" + widget.mmss(widget.length - song.position); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.textDim }
            Rectangle {
                id: track
                anchors { left: played.right; right: left.left; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
                height: 3; radius: 2; color: Qt.alpha(Theme.text, 0.18)
                property bool dragging: false
                property real dragValue: 0
                readonly property real shown: dragging ? dragValue : Math.min(1, song.position / Math.max(1, widget.length))
                Rectangle { width: parent.width * track.shown; height: parent.height; radius: 2; color: Theme.accent }
                Rectangle { visible: seek.containsMouse || track.dragging; x: parent.width * track.shown - 5; anchors.verticalCenter: parent.verticalCenter; width: 10; height: 10; radius: 5; color: Theme.text }
                MouseArea {                                  // click or drag to seek; it lets go of the card's own drag
                    id: seek
                    anchors { fill: parent; topMargin: -9; bottomMargin: -9 }
                    hoverEnabled: true
                    enabled: widget.player?.canSeek ?? false
                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                    function at(m) { return Math.max(0, Math.min(1, m.x / Math.max(1, width))); }
                    onPressed: m => { track.dragging = true; track.dragValue = at(m); }
                    onPositionChanged: m => { if (pressed) track.dragValue = at(m); }
                    onReleased: { song.seek(track.dragValue); track.dragging = false; }
                    onCanceled: track.dragging = false
                }
            }
        }

        Row {                                             // shuffle / previous / play / next / repeat
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 50 }
            spacing: 18
            Repeater {
                model: [{ kind: "shuffle", icon: "shuffle", ok: widget.player?.shuffleSupported, on: widget.player?.shuffle },
                        { kind: "prev", icon: "skip_previous", ok: widget.player?.canGoPrevious },
                        { kind: "play", icon: widget.player?.isPlaying ? "pause" : "play_arrow", ok: true },
                        { kind: "next", icon: "skip_next", ok: widget.player?.canGoNext },
                        { kind: "loop", icon: widget.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat", ok: widget.player?.loopSupported, on: widget.player?.loopState !== MprisLoopState.None }]
                Item {
                    required property var modelData
                    width: 36; height: 36
                    readonly property bool minor: modelData.kind === "shuffle" || modelData.kind === "loop"
                    opacity: modelData.ok ? (hover.hovered ? 1 : 0.85) : 0.35
                    Icon { anchors.centerIn: parent; text: modelData.icon; size: modelData.kind === "play" ? 34 : minor ? 20 : 26; color: modelData.on ? Theme.accent : Theme.text }
                    HoverHandler { id: hover }
                    TapHandler {
                        onTapped: {
                            const p = widget.player;
                            if (!modelData.ok || !p) return;
                            const k = modelData.kind;
                            if (k === "prev") p.previous();
                            else if (k === "next") p.next();
                            else if (k === "shuffle") p.shuffle = !p.shuffle;
                            else if (k === "loop") p.loopState = p.loopState === MprisLoopState.None ? MprisLoopState.Playlist : p.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
                            else p.togglePlaying();
                        }
                    }
                }
            }
        }

        Row {                                             // volume
            visible: widget.player?.volumeSupported ?? false
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 12 }
            spacing: 8
            Icon { anchors.verticalCenter: parent.verticalCenter; size: 18; color: Theme.textDim; text: (widget.player?.volume ?? 1) === 0 ? "volume_off" : "volume_up"
                   TapHandler { onTapped: { const p = widget.player; if (p) p.volume = p.volume === 0 ? 0.5 : 0; } } }
            Slider { width: 200; anchors.verticalCenter: parent.verticalCenter; value: widget.player?.volume ?? 0; onMoved: v => { if (widget.player) widget.player.volume = v; } }
        }
    }
}
