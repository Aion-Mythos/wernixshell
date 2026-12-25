// The top of the control panel: Wi-Fi and Bluetooth with what they are connected to and a small menu each, the other switches, and the sliders for
// volume, microphone and brightness.
import QtQuick
import Quickshell.Bluetooth
import Quickshell.Networking
import Quickshell.Services.Pipewire
import qs.components
import qs.config
import qs.services

Column {
    id: col
    property bool low: false                 // on a low screen
    readonly property int bar: low ? 40 : 52   // the height of a slider
    spacing: low ? 12 : 18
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

    property string menu: ""                 // the menu that is open: "wifi", "bluetooth" or none
    function unfold(name) { menu = menu === name ? "" : name; }
    function fold() {                        // with Escape: the keyboard goes back to the name it hangs under
        (menu === "wifi" ? wifiSwitch : bluetooth).focusName();
        menu = "";
    }

    // The honeycomb: Wi-Fi and Bluetooth large, the others in two staggered rows below. On a low screen all is smaller and the
    // two large ones stand side by side.
    readonly property int gap: 6
    readonly property real big: low ? 76 : 108
    readonly property real cell: low ? 84 : 104
    readonly property var switches: [
        { icon: Notifs.dnd ? "notifications_off" : "notifications", text: "Do not disturb", on: Notifs.dnd, press: () => Notifs.dnd = !Notifs.dnd },
        ...(NightLight.available ? [{ icon: "bedtime", text: "Night light", on: NightLight.on, press: () => NightLight.toggle() }] : []),
        ...(twoLooks ? [{ icon: "contrast", text: "Dark mode", on: Theme.themeMode === "dark", press: () => Themes.setMode(Theme.themeMode === "dark" ? "light" : "dark") }] : []),
        { icon: "coffee", text: "Keep awake", on: KeepAwake.on, press: () => KeepAwake.toggle() },
        { icon: "laptop_chromebook", text: "Lid awake", on: LidAwake.on, press: () => LidAwake.toggle() },
        { icon: "sports_esports", text: "Game mode", on: GameMode.on, press: () => GameMode.toggle() }
    ]
    Item {
        width: parent.width; height: bluetooth.visible ? bluetooth.y + bluetooth.height : wifiSwitch.height
        QuickToggle {
            id: wifiSwitch
            wide: true; size: col.big; width: col.low && bluetooth.visible ? (parent.width - col.gap) / 2 : parent.width
            icon: Networking.wifiEnabled ? "wifi" : "wifi_off"; text: "Wi-Fi"; active: Networking.wifiEnabled
            detail: !Networking.wifiEnabled ? "Off" : col.connectedName || (col.wifi ? "Not connected" : "No adapter")
            onClicked: Networking.wifiEnabled = !Networking.wifiEnabled; unfolded: col.menu === "wifi"; onOpened: col.unfold("wifi")
        }
        QuickToggle {
            id: bluetooth
            wide: true; size: col.big; visible: col.adapter !== null
            x: col.low ? (parent.width + col.gap) / 2 : (col.big * 0.866 + col.gap) / 2; y: col.low ? 0 : (col.big * 0.866 + col.gap) * 0.866; width: parent.width - x
            icon: active ? "bluetooth" : "bluetooth_disabled"; text: "Bluetooth"; active: col.adapter?.enabled ?? false
            detail: !active ? "Off" : col.devices.length === 0 ? "Not connected" : col.devices.length === 1 ? col.devices[0].name : col.devices.length + " devices"
            onClicked: col.adapter.enabled = !col.adapter.enabled; unfolded: col.menu === "bluetooth"; onOpened: col.unfold("bluetooth")
        }
    }
    Loader {      // the menu of one of the two; it looks for networks or devices only while it is here
        visible: active
        active: col.menu !== ""
        width: parent.width
        sourceComponent: col.menu === "wifi" ? wifiMenu : bluetoothMenu
        Component { id: wifiMenu; WifiMenu {} }
        Component { id: bluetoothMenu; BluetoothMenu {} }
    }
    Item {
        id: comb
        readonly property int first: Math.ceil(col.switches.length / 2)      // in the upper row
        readonly property real pitch: col.cell * 0.866 + col.gap
        width: parent.width; height: pitch * 0.866 + col.cell
        Repeater {
            model: col.switches.length
            QuickToggle {
                required property int index
                readonly property var it: col.switches[index]
                readonly property bool lower: index >= comb.first
                size: col.cell; icon: it?.icon ?? ""; text: it?.text ?? ""; active: it?.on ?? false
                x: (lower ? index - comb.first + 0.5 : index) * comb.pitch; y: lower ? comb.pitch * 0.866 : 0
                onClicked: it.press()
            }
        }
    }
    Column {
        width: parent.width
        spacing: 8
        Row {
            visible: (col.sink?.audio ?? null) !== null
            width: parent.width; spacing: 8
            BlockSlider {
                width: parent.width - (outputs.visible ? outputs.width + parent.spacing : 0); height: col.bar
                text: "Volume"; icon: off ? "volume_off" : "volume_up"; iconButton: true
                off: col.sink?.audio?.muted ?? false; value: col.sink?.audio?.volume ?? 0
                onMoved: v => col.sink.audio.volume = v
                onIconClicked: col.sink.audio.muted = !col.sink.audio.muted
            }
            HexButton {      // where the sound comes out; opens the list of outputs
                id: outputs
                visible: col.outputs.length > 1
                size: col.bar; tip: "Choose the output"
                base: col.choosing ? Theme.accent : Theme.surfaceHigh; ink: col.choosing ? Theme.textOnAccent : Theme.text
                onClicked: col.choosing = !col.choosing
                Icon { anchors.horizontalCenter: parent.horizontalCenter; text: col.sink ? col.outputIcon(col.sink) : "speaker"; size: 22; color: outputs.ink }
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
        BlockSlider {
            visible: (col.mic?.audio ?? null) !== null
            width: parent.width; height: col.bar
            text: "Microphone"; icon: off ? "mic_off" : "mic"; iconButton: true
            off: col.mic?.audio?.muted ?? false; value: col.mic?.audio?.volume ?? 0
            onMoved: v => col.mic.audio.volume = v
            onIconClicked: col.mic.audio.muted = !col.mic.audio.muted
        }
        BlockSlider { visible: Brightness.available; width: parent.width; height: col.bar; text: "Brightness"; icon: "brightness_6"; value: Brightness.value; onMoved: v => Brightness.set(v) }
    }
}
