// The Media tab: the cover with its ring of dots on the left; on the right the track and controls, a thin line, and
// the synced lyrics.
import QtQuick
import qs.components
import qs.services

Item {
    id: tab
    implicitWidth: 780; implicitHeight: 480
    Song { id: song; wantLyrics: true }
    CavaFeed { id: cava; bars: 44; active: tab.player?.isPlaying ?? false }       // the music drives the dots around the cover
    readonly property var player: song.player
    function mmss(s) { s = Math.max(0, Math.round(s)); return Math.floor(s / 60) + ":" + String(s % 60).padStart(2, "0"); }

    Item {
        x: 0; y: 0; width: 300; height: 480
        Column {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width; spacing: 16
            Item { width: 268; height: 268; anchors.horizontalCenter: parent.horizontalCenter
                DotRing { anchors.fill: parent; levels: cava.values; spinning: tab.player?.isPlaying ?? false }
                ScallopCover { anchors.centerIn: parent; width: 216; height: 216; source: tab.player?.trackArtUrl ?? "" } }
            Column { width: parent.width; spacing: 4
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: tab.player ? (tab.player.identity ?? "") : ""; color: Theme.textDim; font.family: Theme.fontCity; font.weight: Font.DemiBold; font.pixelSize: 13 }
                Label { width: parent.width; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font.family: Theme.fontScript; font.italic: true; font.pixelSize: 18
                        text: tab.player ? (tab.player.trackAlbum ?? "") : "" } }
        }
    }
    Item {
        x: 324; y: 0; width: 444; height: 218
        Column { anchors.verticalCenter: parent.verticalCenter; width: parent.width; spacing: 6
            Label { width: parent.width; elide: Text.ElideRight; font.family: Theme.fontSerif; font.pixelSize: 38
                    text: tab.player ? (tab.player.trackTitle || "Unknown track") : "Nothing playing" }
            Label { width: parent.width; elide: Text.ElideRight; font.family: Theme.fontScript; font.italic: true; color: Theme.accent; font.pixelSize: 19
                    text: tab.player ? (tab.player.trackArtist || "") : "Start music in any player" }
            Item { width: 1; height: 4 }
            WavySlider { id: wave; width: parent.width; value: song.position / Math.max(1, tab.player?.length ?? 1); visible: tab.player !== null
                         seekable: tab.player?.canSeek ?? false; onSeeked: f => song.seek(f) }
            Row { width: parent.width; visible: tab.player !== null
                  Label { text: tab.mmss(wave.dragging ? wave.dragValue * (tab.player?.length ?? 0) : song.position); width: parent.width / 2; font.family: Theme.fontMono; color: Theme.textDim; font.pixelSize: 12 }
                  Label { text: tab.mmss(tab.player?.length ?? 0); width: parent.width / 2; horizontalAlignment: Text.AlignRight; font.family: Theme.fontMono; color: Theme.textDim; font.pixelSize: 12 } }
            Item { width: 1; height: 6; visible: tab.player !== null }
            MediaControls { anchors.horizontalCenter: parent.horizontalCenter; player: tab.player; visible: tab.player !== null }
        }
    }
    Rectangle { x: 324; y: 226; width: 456; height: 1; color: Theme.outline }
    Item {
        x: 324; y: 236; width: 444; height: 244
        ListView {
            id: list
            anchors.fill: parent
            clip: true
            model: song.lines
            currentIndex: song.index
            highlightRangeMode: ListView.StrictlyEnforceRange       // the line being sung stays in the middle and the rest scroll past
            preferredHighlightBegin: height / 2 - 24; preferredHighlightEnd: height / 2 + 24
            highlightMoveDuration: Theme.dur(350)
            interactive: false
            delegate: Label {
                required property var modelData
                required property int index
                width: list.width; wrapMode: Text.Wrap; horizontalAlignment: Text.AlignHCenter
                topPadding: 6; bottomPadding: 6
                text: modelData.text === "" ? "♪" : modelData.text
                font.pixelSize: index === song.index ? 24 : 17
                font.weight: index === song.index ? Font.Medium : Font.Normal
                color: index === song.index ? Theme.accent : Theme.textDim
                opacity: index === song.index ? 1 : 0.55
                Behavior on opacity { NumberAnimation { duration: Theme.dur(200) } }
            }
        }
        Label { anchors.centerIn: parent; width: parent.width; horizontalAlignment: Text.AlignHCenter; visible: (song.lines?.length ?? 0) === 0; color: Theme.textDim; font.pixelSize: 15
                text: song.status === "loading" ? "Looking for lyrics…" : tab.player ? "No synced lyrics for this track." : "" }
    }
}
