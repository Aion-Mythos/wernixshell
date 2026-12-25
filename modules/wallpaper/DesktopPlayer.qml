// A small music player on the desktop (behind your windows): cover, title and artist, a progress line you can click or
// drag to seek, shuffle / previous / play / next / repeat and a switch between players. It shows only while a player exists. Where it sits is a setting.
import QtQuick
import Quickshell.Services.Mpris
import qs.components
import qs.config
import qs.modules.dashboard
import qs.services

Item {
    id: widget
    anchors.fill: parent
    Song { id: song; follow: Settings.desktop.player }  // finds the player and follows its position
    readonly property var player: song.player
    readonly property string pos: Settings.desktop.playerPosition
    visible: Settings.desktop.player && player !== null && !DashboardState.open       // that one shows the song itself
    opacity: Settings.ready ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 600 } }

    function mmss(s) { s = Math.max(0, Math.round(s)); return String(Math.floor(s / 60)).padStart(2, "0") + ":" + String(s % 60).padStart(2, "0"); }
    readonly property real length: player?.length ?? 0

    Item {
        id: card
        width: 360; height: 212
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

        CutShape { anchors.fill: parent; fill: Theme.panel; topRight: 40; bottomLeft: 40 }

        Row {                                             // cover + words
            x: 16; y: 16; spacing: 14
            Rectangle {
                width: 88; height: 88; color: Theme.surfaceHigh
                // cache: false for the same reason as in CutCover.qml
                Image { anchors.fill: parent; source: widget.player?.trackArtUrl ?? ""; cache: false; fillMode: Image.PreserveAspectCrop; asynchronous: true; sourceSize: Qt.size(176, 176) }
                Icon { anchors.centerIn: parent; visible: !(widget.player?.trackArtUrl); text: "music_note"; size: 36; color: Theme.textDim }
                CutCorners { size: 20 }
            }
            Column {
                anchors.verticalCenter: parent.verticalCenter; width: card.width - 32 - 88 - 14; spacing: 4
                Label { width: parent.width - 24; elide: Text.ElideRight; text: widget.player?.trackTitle || "Unknown track"; font.family: Theme.fontTitle; font.pixelSize: 18 }
                Label { width: parent.width; elide: Text.ElideRight; text: widget.player?.trackArtist || widget.player?.identity || ""; color: Theme.textDim; font.pixelSize: 13 }
                Rectangle {                               // several players open: tap to switch
                    visible: song.playerCount > 1
                    width: Math.min(parent.width, name.implicitWidth + 16); height: 22; color: Theme.surfaceTop
                    Label { id: name; x: 8; width: parent.width - 16; height: parent.height; elide: Text.ElideRight
                            text: (widget.player?.identity ?? "") + ", switch"; font.pixelSize: 11 }
                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: song.cycle() }
                }
            }
        }

        Item {                                            // thick progress bar, the times under it
            x: 16; y: 116; width: parent.width - 32; height: 30
            Label { text: widget.mmss(track.dragging ? track.dragValue * widget.length : song.position); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.textDim; anchors.bottom: parent.bottom }
            Label { anchors { right: parent.right; bottom: parent.bottom }
                    text: "-" + widget.mmss(widget.length - song.position); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.textDim }
            Rectangle {
                id: track
                width: parent.width; height: 8; color: Theme.surfaceTop
                property bool dragging: false
                property real dragValue: 0
                readonly property real shown: dragging ? dragValue : Math.min(1, song.position / Math.max(1, widget.length))
                Rectangle { width: parent.width * track.shown; height: parent.height; color: Theme.accent }
                Rectangle { visible: seek.containsMouse || track.dragging; x: (parent.width - width) * track.shown; y: -3; width: 6; height: 14; color: Theme.text }
                MouseArea {                                  // click or drag to seek; it lets go of the card's own drag
                    id: seek
                    anchors { fill: parent; topMargin: -8; bottomMargin: -8 }
                    hoverEnabled: true
                    preventStealing: true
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
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
            spacing: 16
            Repeater {
                model: [{ kind: "shuffle", icon: "shuffle", ok: widget.player?.shuffleSupported, on: widget.player?.shuffle },
                        { kind: "prev", icon: "skip_previous", ok: widget.player?.canGoPrevious },
                        { kind: "play", icon: widget.player?.isPlaying ? "pause" : "play_arrow", ok: true },
                        { kind: "next", icon: "skip_next", ok: widget.player?.canGoNext },
                        { kind: "loop", icon: widget.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat", ok: widget.player?.loopSupported, on: widget.player?.loopState !== MprisLoopState.None }]
                Item {
                    required property var modelData
                    width: 40; height: 40
                    readonly property bool play: modelData.kind === "play"
                    readonly property bool minor: modelData.kind === "shuffle" || modelData.kind === "loop"
                    opacity: modelData.ok ? (hover.hovered ? 1 : 0.85) : 0.35
                    Hex { visible: parent.play; anchors.centerIn: parent; size: 44; fill: Theme.accent }
                    Icon { anchors.centerIn: parent; text: modelData.icon; size: minor ? 20 : 26; color: parent.play ? Theme.textOnAccent : modelData.on ? Theme.accent : Theme.text }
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
    }
}
