// Quick settings: volume and brightness, then a calm list. Each line says what it is doing; a click switches it,
// and an arrow folds open what belongs to it (networks, devices, the microphone's level, the switches used less).
import QtQuick
import Quickshell
import Quickshell.Services.Mpris
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower
import qs.components
import qs.config
import qs.modules.dashboard
import qs.modules.notifications
import qs.services

Column {
    id: col
    property bool low: false                 // on a low screen
    readonly property int line: low ? 40 : 46   // the height of a line
    spacing: low ? 8 : 16
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var devices: adapter?.devices.values.filter(d => d.connected) ?? []
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) ?? null
    readonly property string connectedName: wifi?.networks.values.find(n => n.connected)?.name ?? ""
    // Dark mode is a switch only when the theme has both looks (and is not a locked Dynamic palette).
    readonly property bool twoLooks: Theme.dynamic ? !Settings.theme.locked
                                                   : (Themes.find(Settings.theme.name)?.flavours ?? []).some(f => f.mode !== Theme.themeMode)

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var mic: Pipewire.defaultAudioSource
    readonly property var outputs: Pipewire.nodes.values.filter(n => n.audio && n.isSink && !n.isStream)
    property bool choosing: false                // the list of outputs is open
    PwObjectTracker { objects: [col.sink, col.mic] }        // a volume is only known for what is tracked
    function outputIcon(node) { return /head(phone|set)|bluez/i.test(node.name + node.description) ? "headphones" : "speaker"; }

    readonly property bool micOn: !(mic?.audio?.muted ?? true)

    property string menu: ""                 // the line that is folded open
    property bool mediaPage: false
    function unfold(name) { menu = menu === name ? "" : name; }
    function fold() {                        // with Escape: the keyboard goes back to the line it hangs under
        ({ volume: mixer.head, wifi: wifiRow, vpn: vpnRow, bluetooth: bluetoothRow, mic: micRow, layout: layoutRow, more: moreRow })[menu].forceActiveFocus();
        menu = "";
    }

    readonly property var others: [
        ...(twoLooks ? [{ icon: "contrast", text: "Dark mode", on: Theme.themeMode === "dark", words: Theme.themeMode === "dark" ? "Dark colours" : "Light colours", press: () => Themes.setMode(Theme.themeMode === "dark" ? "light" : "dark") }] : []),
        { icon: "laptop_chromebook", text: "Absolute Awake", on: LidAwake.on, words: LidAwake.on ? "Stays on with the lid closed" : "Sleeps when you close the lid", press: () => LidAwake.toggle() },
        { icon: "sports_esports", text: "Game mode", on: GameMode.on, words: GameMode.on ? "Effects are off" : "Off", press: () => GameMode.toggle() }
    ]

    readonly property var battery: UPower.displayDevice
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    function span(seconds) {
        const m = Math.round(seconds / 60);
        return (m >= 60 ? Math.floor(m / 60) + " h " : "") + m % 60 + " min";
    }
    Component.onCompleted: Pbd.refresh()

    Column {
        visible: !col.mediaPage
        width: parent.width
        spacing: 8
        Row {
            visible: (col.sink?.audio ?? null) !== null
            width: parent.width; spacing: 4
            PanelSlider {
                width: parent.width - 44
                text: "Volume"; icon: off ? "volume_off" : "volume_up"; iconButton: true
                off: col.sink?.audio?.muted ?? false; value: col.sink?.audio?.volume ?? 0
                onMoved: v => col.sink.audio.volume = v
                onIconClicked: col.sink.audio.muted = !col.sink.audio.muted
            }
            TextButton {      // where the sound comes out; opens the list of outputs
                visible: col.outputs.length > 1
                width: 40; implicitHeight: 36; quiet: !col.choosing
                icon: col.sink ? col.outputIcon(col.sink) : "speaker"; tip: "Choose the output"
                onClicked: col.choosing = !col.choosing
            }
        }
        Column {
            visible: col.choosing && col.outputs.length > 1
            width: parent.width
            Repeater {
                model: col.outputs
                PopoutRow {
                    required property var modelData
                    icon: col.outputIcon(modelData)
                    text: modelData.nickname || modelData.description || modelData.name      // the outputs of one sound card share their description
                    checked: modelData === col.sink
                    onClicked: { Pipewire.preferredDefaultAudioSink = modelData; col.choosing = false; }
                }
            }
        }
        AppMixer { id: mixer; width: parent.width; line: col.line; unfolded: col.menu === "volume"; onToggled: col.unfold("volume") }
        PanelSlider { visible: Brightness.available; width: parent.width - 44; text: "Brightness"; icon: "brightness_6"; value: Brightness.value; onMoved: v => Brightness.set(v) }
    }

    Column {
        visible: !col.mediaPage
        width: parent.width
        spacing: 2
        PanelRow {
            id: wifiRow
            implicitHeight: col.line; more: true; unfolded: col.menu === "wifi"
            icon: on ? "wifi" : "wifi_off"; text: "Wi-Fi"; on: Networking.wifiEnabled
            words: !on ? "Off" : col.connectedName ? "Connected to " + col.connectedName : col.wifi ? "Not connected" : "No adapter"
            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled
            onOpened: col.unfold("wifi")
        }
        Loader { visible: active; active: col.menu === "wifi"; width: parent.width; sourceComponent: WifiMenu {} }      // looks for networks only while it is here
        PanelRow {      // a click switches the last used one
            id: vpnRow
            visible: Vpn.any
            implicitHeight: col.line; more: Vpn.list.length > 1; unfolded: col.menu === "vpn" && more
            icon: "key"; text: "VPN"; on: Vpn.on || Vpn.busy
            words: Vpn.words
            onClicked: Vpn.toggle()
            onOpened: col.unfold("vpn")
        }
        Loader { visible: active; active: col.menu === "vpn" && vpnRow.more; width: parent.width; sourceComponent: VpnMenu {} }
        PanelRow {
            id: bluetoothRow
            visible: col.adapter !== null
            implicitHeight: col.line; more: true; unfolded: col.menu === "bluetooth"
            icon: on ? "bluetooth" : "bluetooth_disabled"; text: "Bluetooth"; on: col.adapter?.enabled ?? false
            words: !on ? "Off" : col.devices.length === 0 ? "On, nothing connected" : col.devices.length === 1 ? "Connected to " + col.devices[0].name : col.devices.length + " devices connected"
            onClicked: col.adapter.enabled = !col.adapter.enabled
            onOpened: col.unfold("bluetooth")
        }
        Loader { visible: active; active: col.menu === "bluetooth"; width: parent.width; sourceComponent: BluetoothMenu {} }
        PanelRow {
            implicitHeight: col.line
            icon: on ? "notifications_off" : "notifications"; text: "Do not disturb"; on: Notifs.dnd
            words: on ? "Notifications stay quiet" : "Notifications pop up"
            onClicked: Notifs.dnd = !Notifs.dnd
        }
        PanelRow {
            visible: NightLight.available
            implicitHeight: col.line
            icon: "bedtime"; text: "Night light"; on: NightLight.on
            words: on ? "Warm, " + NightLight.temperature + " K" : "Off"
            onClicked: NightLight.toggle()
        }
        PanelRow {
            implicitHeight: col.line
            icon: "coffee"; text: "Keep awake"; on: KeepAwake.on
            words: on ? "The screen stays on" : "The screen may sleep"
            onClicked: KeepAwake.toggle()
        }
        PanelRow {
            id: micRow
            visible: (col.mic?.audio ?? null) !== null
            implicitHeight: col.line; more: true; unfolded: col.menu === "mic"
            icon: on ? "mic" : "mic_off"; text: "Microphone"; on: col.micOn
            words: on ? "On, " + Math.round((col.mic?.audio?.volume ?? 0) * 100) + "%" : "Muted"
            onClicked: col.mic.audio.muted = !col.mic.audio.muted
            onOpened: col.unfold("mic")
        }
        Loader {
            visible: active; active: col.menu === "mic"; width: parent.width
            sourceComponent: PanelSlider { text: "Microphone level"; icon: off ? "mic_off" : "mic"; off: !col.micOn; value: col.mic?.audio?.volume ?? 0; onMoved: v => col.mic.audio.volume = v }
        }
        PanelRow {
            id: powerRow
            visible: col.battery?.isLaptopBattery ?? false
            implicitHeight: col.line; pressable: false
            icon: "bolt"; text: "Power mode"
            words: Pbd.running && !Pbd.manual ? "Automatic" : PowerProfiles.profile === PowerProfile.PowerSaver ? "Saves battery" : PowerProfiles.profile === PowerProfile.Performance ? "Fastest" : "Balanced"
        }
        Segmented {     // on a line of its own: the panel is narrow
            visible: powerRow.visible; x: 60
            options: [{ value: PowerProfile.PowerSaver, label: "Saver" }, { value: PowerProfile.Balanced, label: "Balanced" },
                      ...(PowerProfiles.hasPerformanceProfile ? [{ value: PowerProfile.Performance, label: "Fast" }] : [])]
            current: PowerProfiles.profile
            onPicked: v => { PowerProfiles.profile = v; again.restart(); }
            Timer { id: again; interval: 500; onTriggered: Pbd.refresh() }      // a picked mode is no longer the automatic one
        }
        PanelRow {
            implicitHeight: col.line
            icon: "monitoring"; text: "System monitor"; words: "Ctrl+Shift+Esc"
            // same toggle as the key, which lives in the Hyprland config
            onClicked: { Notifs.panelOpen = false; Quickshell.execDetached(["hyprctl", "eval", 'require("utils.functions").toggle("sysmon")()']); }
        }
        PanelRow {
            id: layoutRow
            implicitHeight: col.line; more: true; unfolded: col.menu === "layout"
            icon: "dashboard"; text: "Window layout"; on: true
            words: HyprLayout.labelOf(HyprLayout.current)
            onClicked: col.unfold("layout")
            onOpened: col.unfold("layout")
        }
        Repeater {
            model: col.menu === "layout" ? HyprLayout.layouts : []
            PopoutRow {
                required property var modelData
                x: 16; width: col.width - 16
                icon: modelData.icon; text: modelData.label; note: modelData.note
                checked: modelData.id === HyprLayout.current
                onClicked: HyprLayout.set(modelData.id)
            }
        }
        PanelRow {
            id: moreRow
            implicitHeight: col.line; more: true; unfolded: col.menu === "more"
            icon: "tune"; text: "More switches"
            words: col.others.filter(o => o.on).map(o => o.text).join(", ") || col.others.map(o => o.text).join(", ")
            onClicked: col.unfold("more"); onOpened: col.unfold("more")
        }
        Repeater {
            model: col.menu === "more" ? col.others.length : 0
            PanelRow {
                required property int index
                readonly property var it: col.others[index]
                x: 16; width: col.width - 16; implicitHeight: col.line
                icon: it?.icon ?? ""; text: it?.text ?? ""; words: it?.words ?? ""; on: it?.on ?? false
                onClicked: it.press()
            }
        }
    }

    Column {
        visible: !col.mediaPage
        width: parent.width
        spacing: 2
        Song { id: song; follow: false }
        PanelRow {
            id: mediaRow
            visible: (song.player?.trackTitle ?? "") !== ""
            implicitHeight: col.line
            icon: "music_note"; cover: song.cover; text: song.player?.trackTitle ?? ""; words: song.player?.trackArtist || song.player?.identity || ""
            onClicked: col.mediaPage = true
            TextButton { width: 40; implicitHeight: 36; quiet: true; icon: song.player?.isPlaying ? "pause" : "play_arrow"; tip: song.player?.isPlaying ? "Pause" : "Play"; onClicked: song.player.togglePlaying() }
        }
        PanelRow {
            visible: col.battery?.isLaptopBattery ?? false
            implicitHeight: col.line
            readonly property real remaining: Pbd.timeLeft >= 0 ? Pbd.timeLeft : col.battery?.timeToEmpty ?? 0
            icon: col.charging ? "battery_charging_full" : "battery_full"; text: "Battery " + Math.round((col.battery?.percentage ?? 0) * 100) + "%"
            words: col.charging ? "Charging" + (col.battery.timeToFull > 0 ? ", full in " + col.span(col.battery.timeToFull) : "") : !UPower.onBattery ? "Plugged in" : "On battery" + (remaining > 0 ? ", about " + col.span(remaining) + " left" : "")
            onClicked: PopoutState.openSettings("Power")
        }
    }

    Column {
        visible: col.mediaPage
        width: parent.width
        spacing: 10
        Row {
            width: parent.width; spacing: 8
            TextButton { icon: "arrow_back"; tip: "Back to Quick Settings"; quiet: true; onClicked: col.mediaPage = false }
            Label { text: "Now playing"; font.pixelSize: 18; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
        }
        Song { id: detailSong; follow: col.mediaPage }
        Flow {
            width: parent.width; spacing: 4
            visible: Mpris.players.values.length > 1
            Repeater {
                model: Mpris.players.values
                TextButton {
                    required property var modelData
                    text: modelData.identity; implicitHeight: 30
                    quiet: modelData !== detailSong.player
                    ink: modelData === detailSong.player ? Theme.accent : Theme.text
                    onClicked: detailSong.preferred = modelData.dbusName
                }
            }
        }
        Row {
            width: parent.width; spacing: 12
            CutCover { width: 84; height: 84; cut: 14; source: detailSong.cover }
            Column {
                width: parent.width - 96; anchors.verticalCenter: parent.verticalCenter; spacing: 4
                Label { width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; font.pixelSize: 18; font.weight: Font.DemiBold; text: detailSong.player?.trackTitle || "Nothing playing" }
                Label { width: parent.width; wrapMode: Text.Wrap; textFormat: Text.PlainText; color: Theme.textDim; text: detailSong.player?.trackArtist || detailSong.player?.identity || "" }
            }
        }
        CavaFeed { id: mediaLevels; bars: 48; active: col.mediaPage && (detailSong.player?.isPlaying ?? false) }
        MediaBars { width: parent.width; height: 48; count: 48; values: mediaLevels.values; max: 1; tint: Qt.alpha(Theme.text, 0.5); nowTint: Theme.accent }
        WavySlider { width: parent.width; value: detailSong.position / Math.max(1, detailSong.player?.length ?? 1); seekable: detailSong.player?.canSeek ?? false; onSeeked: f => detailSong.seek(f) }
        Row {
            width: parent.width; spacing: 8
            MediaControls { player: detailSong.player; anchors.verticalCenter: parent.verticalCenter }
            TextButton {
                visible: detailSong.player?.shuffleSupported ?? false
                icon: "shuffle"; tip: "Shuffle"; quiet: !(detailSong.player?.shuffle ?? false)
                ink: detailSong.player?.shuffle ? Theme.accent : Theme.text
                onClicked: detailSong.player.shuffle = !detailSong.player.shuffle
            }
            TextButton {
                visible: detailSong.player?.loopSupported ?? false
                icon: detailSong.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                tip: detailSong.player?.loopState === MprisLoopState.Track ? "Repeat track" : detailSong.player?.loopState === MprisLoopState.Playlist ? "Repeat playlist" : "Repeat off"
                quiet: detailSong.player?.loopState === MprisLoopState.None
                ink: detailSong.player?.loopState !== MprisLoopState.None ? Theme.accent : Theme.text
                onClicked: detailSong.player.loopState = detailSong.player.loopState === MprisLoopState.None ? MprisLoopState.Playlist : detailSong.player.loopState === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None
            }
        }
    }
}
