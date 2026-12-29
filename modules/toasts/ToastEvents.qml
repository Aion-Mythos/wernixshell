// Turns system events into toasts: charger plugged or unplugged, low battery, memory or disk almost full, and the quick switches.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.services
import "../../utils/Stats.js" as Stats

Scope {
    id: events
    property bool armed: false                      // ignore the first values read at start-up
    Timer { interval: 3000; running: true; onTriggered: events.armed = true }

    readonly property var battery: UPower.displayDevice
    readonly property bool present: battery?.isPresent ?? false
    property int warned: 100                        // lowest warning level already shown (20, then 10, then 5)

    Connections {
        target: events.battery
        function onStateChanged() {
            if (!events.armed || !events.present) return;
            const s = events.battery.state;
            if (s === UPowerDeviceState.Charging) { Toasts.show("battery_charging_full", "Charger connected", Math.round(events.battery.percentage * 100) + "%"); events.warned = 100; }
            else if (s === UPowerDeviceState.Discharging) Toasts.show("battery_std", "On battery", Math.round(events.battery.percentage * 100) + "%");
            else if (s === UPowerDeviceState.FullyCharged) Toasts.show("battery_full", "Battery full");
        }
        function onPercentageChanged() {
            if (!events.armed || !events.present || events.battery.state === UPowerDeviceState.Charging) return;
            const pct = Math.round(events.battery.percentage * 100);
            for (const level of [5, 10, 20])
                if (pct <= level && events.warned > level) { events.warned = level; Toasts.show("battery_alert", "Battery low", pct + "% left. Plug in the charger.", "warning"); break; }
        }
    }
    Connections { target: GameMode; function onOnChanged() { Toasts.show("sports_esports", GameMode.on ? "Game mode on" : "Game mode off"); } }
    Connections { target: KeepAwake; function onOnChanged() { Toasts.show("coffee", KeepAwake.on ? "Keeping awake" : "Sleep allowed again"); } }
    Connections { target: LidAwake; function onOnChanged() { Toasts.show("laptop_chromebook", LidAwake.on ? "Absolute Awake on" : "Absolute Awake off", LidAwake.on ? "Tasks keep running with the lid closed." : "Closing the lid suspends again."); } }
    Connections { target: NightLight; function onSwitched() { Toasts.show("bedtime", NightLight.on ? "Night light on" : "Night light off"); } }
    Connections { target: Notifs; function onDndChanged() { if (events.armed) Toasts.show(Notifs.dnd ? "notifications_off" : "notifications", Notifs.dnd ? "Do not disturb on" : "Do not disturb off"); } }
    Connections { target: Networking; function onWifiEnabledChanged() { if (events.armed) Toasts.show(Networking.wifiEnabled ? "wifi" : "wifi_off", Networking.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off"); } }

    // Memory every 30 seconds and the disk every 10 minutes: one warning when it is nearly full.
    property var memoryState: ({})
    property var diskState: ({})
    FileView { id: meminfo; path: "/proc/meminfo"; onLoaded: if (Stats.warn(events.memoryState, Stats.memoryUsed(text()), 0.93)) Toasts.show("developer_board", "Memory almost full", "Close something you do not need. The dashboard shows what uses it.", "warning") }
    Timer { interval: 30000; repeat: true; running: true; onTriggered: meminfo.reload() }
    Process {
        id: df
        command: ["df", "--output=pcent", "/"]
        stdout: StdioCollector { onStreamFinished: { const full = parseInt(text.match(/(\d+)%/)?.[1]) || 0; if (Stats.warn(events.diskState, full / 100, 0.95)) Toasts.show("hard_drive", "Disk almost full", (100 - full) + "% is free.", "warning"); } }
    }
    Timer { interval: 600000; repeat: true; running: true; triggeredOnStart: true; onTriggered: df.running = true }
}
