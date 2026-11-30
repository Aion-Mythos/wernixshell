// Turns system events into toasts: charger plugged or unplugged, low battery, and the quick switches.
import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.UPower
import qs.services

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
    Connections { target: LidAwake; function onOnChanged() { Toasts.show("laptop_chromebook", LidAwake.on ? "Lid awake on" : "Lid awake off", LidAwake.on ? "Tasks keep running with the lid closed." : "Closing the lid suspends again."); } }
    Connections { target: Notifs; function onDndChanged() { if (events.armed) Toasts.show(Notifs.dnd ? "notifications_off" : "notifications", Notifs.dnd ? "Do not disturb on" : "Do not disturb off"); } }
    Connections { target: Networking; function onWifiEnabledChanged() { if (events.armed) Toasts.show(Networking.wifiEnabled ? "wifi" : "wifi_off", Networking.wifiEnabled ? "Wi-Fi on" : "Wi-Fi off"); } }
}
