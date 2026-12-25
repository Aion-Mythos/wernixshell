// Quick toggles you can reach while locked: Wi-Fi, Bluetooth, Do Not Disturb and the volume. Nothing here shows or
// opens anything private; it is the same switches as the quick settings panel. Off by default
// (Settings > Lock Screen > Quick toggles). Designed at 1920 x 1080; LockSurface scales it.
import QtQuick
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import qs.components
import qs.config
import qs.services

Row {
    id: row
    property bool preview: false
    visible: Settings.lock.quickToggles
    spacing: 8
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property real volume: preview ? 0.6 : sink?.audio?.volume ?? 0
    readonly property bool muted: !preview && (sink?.audio?.muted ?? false)
    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    LockToggle { preview: row.preview; icon: row.preview || Networking.wifiEnabled ? "wifi" : "wifi_off"; active: row.preview || Networking.wifiEnabled
                 onClicked: Networking.wifiEnabled = !Networking.wifiEnabled }
    LockToggle { preview: row.preview; visible: row.preview || row.adapter !== null; icon: row.preview || row.adapter?.enabled ? "bluetooth" : "bluetooth_disabled"; active: row.preview || (row.adapter?.enabled ?? false)
                 onClicked: row.adapter.enabled = !row.adapter.enabled }
    LockToggle { preview: row.preview; icon: Notifs.dnd ? "notifications_off" : "notifications"; active: Notifs.dnd
                 onClicked: Notifs.dnd = !Notifs.dnd }
    CutShape {
        anchors.verticalCenter: parent.verticalCenter
        height: 56; width: 220; topRight: 18; bottomLeft: 18
        visible: row.preview || row.sink !== null
        fill: Theme.surfaceHigh
        Icon { id: speaker; x: 16; anchors.verticalCenter: parent.verticalCenter; text: row.muted ? "volume_off" : "volume_up"; size: 26
               MouseArea { anchors { fill: parent; margins: -6 } enabled: !row.preview; onClicked: if (row.sink?.audio) row.sink.audio.muted = !row.sink.audio.muted } }
        Slider { anchors { left: speaker.right; leftMargin: 10; right: parent.right; rightMargin: 16; verticalCenter: parent.verticalCenter }
                 enabled: !row.preview; value: row.volume
                 onMoved: v => { if (row.sink?.audio) row.sink.audio.volume = v; } }
    }
}
