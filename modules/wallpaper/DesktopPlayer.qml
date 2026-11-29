// A small music player on the desktop (behind your windows): cover, title and artist, a progress line with the time
// played and left, and previous / play / next. It shows only while a player exists. Where it sits is a setting.
import QtQuick
import Quickshell.Widgets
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
        width: 340; height: 176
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
            }
        }

        Item {                                            // progress line with the times either side
            x: 16; y: 96; width: parent.width - 32; height: 16
            Label { id: played; text: widget.mmss(song.position); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.textDim; anchors.verticalCenter: parent.verticalCenter }
            Label { id: left; anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                    text: "-" + widget.mmss(widget.length - song.position); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.textDim }
            Rectangle {
                anchors { left: played.right; right: left.left; leftMargin: 10; rightMargin: 10; verticalCenter: parent.verticalCenter }
                height: 3; radius: 2; color: Qt.alpha(Theme.text, 0.18)
                Rectangle { width: parent.width * Math.min(1, song.position / Math.max(1, widget.length)); height: parent.height; radius: 2; color: Theme.accent }
            }
        }

        Row {                                             // previous / play / next
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 14 }
            spacing: 26
            Repeater {
                model: [{ kind: "prev", icon: "skip_previous", ok: widget.player?.canGoPrevious },
                        { kind: "play", icon: widget.player?.isPlaying ? "pause" : "play_arrow", ok: true },
                        { kind: "next", icon: "skip_next", ok: widget.player?.canGoNext }]
                Item {
                    required property var modelData
                    width: 36; height: 36
                    opacity: modelData.ok ? (hover.hovered ? 1 : 0.85) : 0.35
                    Icon { anchors.centerIn: parent; text: modelData.icon; size: modelData.kind === "play" ? 34 : 26 }
                    HoverHandler { id: hover }
                    TapHandler {
                        onTapped: {
                            if (!modelData.ok || !widget.player) return;
                            if (modelData.kind === "prev") widget.player.previous();
                            else if (modelData.kind === "next") widget.player.next();
                            else widget.player.togglePlaying();
                        }
                    }
                }
            }
        }
    }
}
